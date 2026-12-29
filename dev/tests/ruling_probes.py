"""Run from the temporary directory created by rulings.test.sh."""

import asyncio
import importlib
import inspect
import operator
import pickle
import re
import subprocess
import sys
import traceback
from dataclasses import FrozenInstanceError, dataclass
from functools import wraps
from pathlib import Path
from typing import NamedTuple, Protocol, get_args, get_type_hints, runtime_checkable
from unittest.mock import AsyncMock

import pytest


def run_tool(directory: Path, *args: str, expected: int = 0) -> str:
    result = subprocess.run(
        args,
        cwd=directory,
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        timeout=30,
    )
    assert result.returncode == expected, (args, result.returncode, result.stdout)
    return result.stdout


def run_pytest(directory: Path, *args: str, expected: int = 0) -> str:
    return run_tool(
        directory, sys.executable, "-I", "-m", "pytest", "-q", "--tb=line", "--color=no", *args, expected=expected
    )


def probe_unregistered_marker() -> None:
    directory = Path("marker")
    directory.mkdir()
    (directory / "test_marker.py").write_text(
        """import pytest


@pytest.mark.slowx
def test_marker():
    assert True
"""
    )
    normal = run_pytest(directory)
    assert "1 passed" in normal, normal
    assert "PytestUnknownMarkWarning: Unknown pytest.mark.slowx" in normal, normal
    strict = run_pytest(directory, "--strict-markers", expected=2)
    assert "'slowx' not found in `markers` configuration option" in strict, strict


def probe_patch_where_used_and_autospec_rejects_wrong_arity() -> None:
    directory = Path("patch")
    directory.mkdir()
    (directory / "boundary.py").write_text("def read(key):\n    return 'real:' + key\n")
    (directory / "service.py").write_text("from boundary import read\n\ndef fetch(key):\n    return read(key)\n")
    (directory / "test_patch.py").write_text(
        """from unittest.mock import patch
import pytest
import boundary
import service

def test_lookup():
    with patch("boundary.read", return_value="source"):
        assert boundary.read("") == "source"
        assert service.fetch("") == "real:"
    with patch("service.read", autospec=True, return_value="local"):
        assert service.fetch("abc") == "local"
        assert boundary.read("abc") == "real:abc"
        for read in (boundary.read, service.read):
            with pytest.raises(TypeError):
                read()
            with pytest.raises(TypeError):
                read("a", "b")
"""
    )
    output = run_pytest(directory)
    assert "1 passed" in output, output


def probe_called_once_before_awaited_once() -> None:
    read = AsyncMock(return_value="payload")
    pending = read("key")
    read.assert_called_once()
    with pytest.raises(AssertionError):
        read.assert_awaited_once()
    assert asyncio.run(pending) == "payload"
    read.assert_awaited_once()


def probe_yield_teardown_scope_and_autouse() -> None:
    directory = Path("fixtures")
    directory.mkdir()
    (directory / "conftest.py").write_text(
        """import pytest

def record(event):
    with open("events", "a") as log:
        print(event, file=log)

@pytest.fixture(scope="session")
def shared():
    record("session")

@pytest.fixture(scope="module")
def group(shared):
    record("module")

@pytest.fixture(autouse=True)
def implicit():
    record("autouse")

@pytest.fixture
def resource(group):
    record("setup")
    yield record
    record("cleanup")
"""
    )
    for module in ("one", "two"):
        (directory / f"test_{module}.py").write_text(
            """def test_first(resource):
    resource("first")

def test_second(resource):
    resource("second")
"""
        )
    output = run_pytest(directory)
    assert "4 passed" in output, output
    events = (directory / "events").read_text().splitlines()
    module_events = ["module", "autouse", "setup", "first", "cleanup", "autouse", "setup", "second", "cleanup"]
    assert events == ["session", *module_events, *module_events], events


def probe_tmp_path_distinct_paths_and_configured_cleanup() -> None:
    directory = Path("paths")
    directory.mkdir()
    (directory / "test_paths.py").write_text(
        """from pathlib import Path
import pytest

@pytest.mark.parametrize("value", ["", "other"])
def test_files(tmp_path, value):
    assert isinstance(tmp_path, Path) and tmp_path.is_dir()
    target = tmp_path / "data"
    assert not target.exists()
    target.write_text(value)
    assert target.read_text() == value
    with open("paths", "a") as log:
        print(tmp_path, file=log)
"""
    )
    output = run_pytest(directory, "--basetemp=base", "-o", "tmp_path_retention_policy=failed")
    assert "2 passed" in output, output
    paths = [Path(line) for line in (directory / "paths").read_text().splitlines()]
    assert len(set(paths)) == len(paths) == 2, paths
    assert all(not path.exists() for path in paths), paths

    root = directory.resolve() / "default"
    root.mkdir()
    runs = []
    with pytest.MonkeyPatch.context() as patch:
        patch.setenv("PYTEST_DEBUG_TEMPROOT", str(root))
        for _ in range(4):
            output = run_pytest(directory)
            assert "2 passed" in output, output
            run = Path((directory / "paths").read_text().splitlines()[-1]).parent
            assert run.is_relative_to(root), run
            assert run not in runs, run
            runs.append(run)
            assert all(path.is_dir() for path in runs[-3:]), runs
    assert not runs[0].exists(), runs


def probe_parametrize_collected_ids_and_k_selection() -> None:
    directory = Path("ids")
    directory.mkdir()
    (directory / "test_ids.py").write_text(
        """import pytest

@pytest.mark.parametrize("value", ["red", "redwood", 42, -7, True, False])
def test_plain(value):
    assert value is not None

@pytest.mark.parametrize("value", [object(), (1, 2)], ids=["record", "pair"])
def test_custom(value):
    assert value is not None
"""
    )
    collected = run_pytest(directory, "--collect-only")
    expected = [
        f"test_ids.py::test_plain[{value}]" for value in ("red", "redwood", 42, -7, True, False)
    ] + ["test_ids.py::test_custom[record]", "test_ids.py::test_custom[pair]"]
    assert [line for line in collected.splitlines() if "::" in line] == expected, collected
    selected = run_pytest(directory, "-vv", "-k", "redwood or pair")
    assert "2 passed, 6 deselected" in selected, selected
    assert "test_ids.py::test_plain[redwood] PASSED" in selected, selected
    assert "test_ids.py::test_custom[pair] PASSED" in selected, selected


def probe_pyproject_strict_markers_rejects_only_typo() -> None:
    directory = Path("registered")
    directory.mkdir()
    (directory / "pyproject.toml").write_text(
        """[tool.pytest.ini_options]
addopts = "--strict-markers"
markers = ["slow", "unit", "integration"]
"""
    )
    (directory / "test_registered.py").write_text(
        """import pytest

@pytest.mark.slow
@pytest.mark.unit
@pytest.mark.integration
def test_registered():
    assert True
"""
    )
    output = run_pytest(directory)
    assert "1 passed" in output and "PytestUnknownMarkWarning" not in output, output
    (directory / "test_typo.py").write_text("import pytest\n@pytest.mark.slowx\ndef test_typo(): pass\n")
    typo = run_pytest(directory, expected=2)
    assert "'slowx' not found in `markers` configuration option" in typo, typo


def probe_coverage_term_missing_reports_unexecuted_lines() -> None:
    directory = Path("coverage")
    (directory / "src").mkdir(parents=True)
    (directory / "src" / "example.py").write_text(
        """def label(key):
    if key:
        return "present"
    return "empty"
"""
    )
    (directory / "test_example.py").write_text(
        'from src.example import label\n\ndef test_label():\n    assert label("x") == "present"\n'
    )
    output = run_pytest(directory, "--cov=src", "--cov-report=term-missing")
    assert "1 passed" in output, output
    assert re.search(r"^src/example\.py\s+4\s+1\s+75%\s+4\s*$", output, re.MULTILINE), output


def probe_async_strict_default_and_auto_override_and_config() -> None:
    directory = Path("async")
    directory.mkdir()
    (directory / "test_unmarked.py").write_text(
        'async def test_unmarked():\n    assert False, "unmarked body ran"\n'
    )
    strict = run_pytest(directory, "-vv", expected=1)
    assert "collected 1 item" in strict and "1 passed" not in strict, strict
    assert "1 failed" in strict and "async def functions are not natively supported" in strict, strict
    assert "unmarked body ran" not in strict, strict
    override = run_pytest(directory, "-o", "asyncio_mode=auto", expected=1)
    (directory / "pyproject.toml").write_text('[tool.pytest.ini_options]\nasyncio_mode = "auto"\n')
    configured = run_pytest(directory, expected=1)
    for auto in (override, configured):
        assert "1 failed" in auto and "assert False" in auto, auto
        assert "AssertionError: unmarked body ran" in auto, auto


def probe_strict_async_fixture_decorator_for_marked_consumer() -> None:
    directory = Path("async_fixture")
    directory.mkdir()
    for decorator in ("pytest_asyncio", "pytest"):
        (directory / f"test_{decorator}.py").write_text(
            f"""import pytest
import pytest_asyncio

@{decorator}.fixture
async def payload():
    return "ready"

@pytest.mark.asyncio
async def test_consumer(payload):
    assert payload == "ready"
"""
        )
    accepted = run_pytest(directory, "test_pytest_asyncio.py")
    assert "1 passed" in accepted, accepted
    rejected = run_pytest(directory, "test_pytest.py", expected=1)
    assert "1 error" in rejected, rejected
    assert "'test_consumer' requested an async fixture 'payload', with no plugin or hook" in rejected, rejected


def probe_union_annotations_evaluate_at_runtime() -> None:
    def label(value: str | int) -> str | None:
        return str(value) or None

    hints = get_type_hints(label)
    assert get_args(hints["value"]) == (str, int)
    assert get_args(hints["return"]) == (str, type(None))


def probe_protocol_accepts_unrelated_implementations() -> None:
    @runtime_checkable
    class Readable(Protocol):
        def read(self) -> str: ...

    class Reader:
        def read(self) -> str:
            return "data"

    assert Readable not in Reader.__mro__
    assert isinstance(Reader(), Readable)
    assert not isinstance("read", Readable)


def probe_only_plain_dataclass_allows_field_assignment() -> None:
    @dataclass(frozen=True)
    class Frozen:
        value: int

    @dataclass
    class Mutable:
        value: int

    class Row(NamedTuple):
        value: int

    frozen, mutable, row = Frozen(1), Mutable(1), Row(1)
    with pytest.raises(FrozenInstanceError):
        frozen.value = 2
    with pytest.raises(AttributeError):
        row.value = 2
    mutable.value = 2
    assert (frozen.value, mutable.value, row.value) == (1, 2, 1)


def probe_explicit_implicit_and_suppressed_exception_chains() -> None:
    for mode in ("explicit", "implicit", "suppressed"):
        original = ValueError("input")
        with pytest.raises(RuntimeError) as caught:
            try:
                raise original
            except ValueError as error:
                if mode == "explicit":
                    raise RuntimeError("output") from error
                if mode == "suppressed":
                    raise RuntimeError("output") from None
                raise RuntimeError("output")
        exc = caught.value
        assert exc.__context__ is original
        assert exc.__cause__ is (original if mode == "explicit" else None)
        assert exc.__suppress_context__ is (mode != "implicit")
        rendered = "".join(traceback.format_exception(exc))
        assert ("During handling" in rendered) == (mode == "implicit"), rendered
        assert ("ValueError: input" in rendered) == (mode != "suppressed"), rendered


def probe_wraps_preserves_name_doc_and_signature() -> None:
    def label(value: int) -> str:
        """Label the value."""
        return str(value)

    def wrapper(*args, **kwargs):
        return label(*args, **kwargs)

    assert wrapper.__name__ != label.__name__
    assert wrapper.__doc__ != label.__doc__
    assert inspect.signature(wrapper) != inspect.signature(label)
    decorated = wraps(label)(wrapper)
    assert decorated.__name__ == label.__name__
    assert decorated.__doc__ == label.__doc__
    assert inspect.signature(decorated) == inspect.signature(label)
    assert decorated(17) == "17"


def probe_path_composes_and_reads_a_local_file() -> None:
    folder = Path("local files")
    folder.mkdir()
    target = folder / "data.txt"
    assert target.parts == ("local files", "data.txt")
    target.write_text("data")
    assert target.read_text() == "data"


def probe_kebab_case_rejects_import_syntax_but_loads_dynamically() -> None:
    Path("my-script.py").write_text("value = 'kebab'\n")
    Path("my_script.py").write_text("value = 'snake'\n")
    with pytest.raises(SyntaxError):
        compile("import my-script", "<import>", "exec")
    with pytest.MonkeyPatch.context() as patch:
        patch.syspath_prepend(str(Path.cwd()))
        import my_script

        assert my_script.value == "snake"
        assert importlib.import_module("my-script").value == "kebab"


def probe_mutable_default_is_shared_but_none_creates_fresh_lists() -> None:
    run_tool(
        Path.cwd(), sys.executable, "-I", "-c",
        """def bad(items=[]):
    return items

shared = bad()
shared.append("one")
assert bad() == ["one"]
bad().append("two")
assert bad() is bad() is shared
assert bad() == ["one", "two"]
""",
    )

    def good(items=None):
        items = [] if items is None else items
        return items

    good().append("one")
    assert good() == [] and good() is not good(None)
    supplied = []
    assert good(supplied) is supplied


def probe_slots_block_dynamic_attributes_only_without_instance_dict() -> None:
    class Fixed:
        __slots__ = ("name",)

    class Base:
        pass

    class Inherited(Base):
        __slots__ = ("name",)

    class Declared:
        __slots__ = ("__dict__", "name")

    fixed = Fixed()
    fixed.name = "fixed"
    assert fixed.name == "fixed" and not hasattr(fixed, "__dict__")
    with pytest.raises(AttributeError):
        fixed.extra = "new"
    for instance in (Inherited(), Declared()):
        instance.extra = "new"
        assert instance.__dict__ == {"extra": "new"}


class Class:
    def __init__(self) -> None:
        self.__double_leading = "base"

    def read(self) -> str:
        return self.__double_leading


class Child(Class):
    def __init__(self) -> None:
        super().__init__()
        self.__double_leading = "child"


def probe_mangled_attributes_keep_separate_names_in_subclasses() -> None:
    child = pickle.loads(pickle.dumps(Child()))
    assert child._Class__double_leading == "base"
    assert child._Child__double_leading == "child"
    with pytest.raises(AttributeError):
        _ = child.__double_leading
    child.__double_leading = "unmangled"
    assert child.read() == "base"
    child._Class__double_leading = "patched"
    assert child.read() == "patched"


def probe_identity_ignores_overloaded_equality() -> None:
    class Pretender:
        def __eq__(self, other: object) -> bool:
            return other is None

    value = Pretender()
    assert operator.eq(value, None)
    assert value is not None


def probe_isinstance_accepts_subclasses() -> None:
    child = Child()
    assert isinstance(child, Class) and type(child) is not Class
    assert not isinstance(Class(), Child)


def probe_ruff_sorts_used_imports_with_default_and_f_only_config() -> None:
    directory = Path("sorting")
    directory.mkdir()
    source = directory / "unsorted.py"
    unsorted = "import sys\nimport os\n\nprint(os, sys)\n"
    sorted_source = "import os\nimport sys\n\nprint(os, sys)\n"
    for config in ("isolated", "F-only"):
        options = ["--isolated"] if config == "isolated" else []
        if config == "F-only":
            (directory / "pyproject.toml").write_text('[tool.ruff.lint]\nselect = ["F"]\n')
        source.write_text(unsorted)
        run_tool(directory, "ruff", "check", "--fix", *options, "--no-cache", source.name)
        actual = source.read_text()
        if config == "isolated":
            assert actual == sorted_source, actual
        else:
            assert actual == unsorted, actual
        source.write_text(unsorted)
        run_tool(directory, "ruff", "check", "--extend-select", "I", "--fix", *options, "--no-cache", source.name)
        assert source.read_text() == sorted_source, (config, source.read_text())


def probe_ruff_formats_and_lints() -> None:
    directory = Path("formatting")
    directory.mkdir()
    source = directory / "sample.py"
    source.write_text("answer=  42\n")
    run_tool(directory, "ruff", "format", "--isolated", source.name)
    assert source.read_text() == "answer = 42\n"
    source.write_text("import sys\n\nanswer = 42\n")
    output = run_tool(directory, "ruff", "check", "--isolated", source.name, expected=1)
    assert "F401" in output and "sys" in output, output
    run_tool(directory, "ruff", "check", "--extend-select", "I", "--fix", "--isolated", source.name)
    assert source.read_text().strip() == "answer = 42"


def probe_missing_key_raises_until_dotenv_loads_local_values() -> None:
    directory = Path("environment")
    directory.mkdir()
    (directory / ".env").write_text("API_KEY=local\nAPI_KEY_EXTRA=other\n")
    subprocess.run(
        [sys.executable, "-I", "-c", """import os
import pytest
from dotenv import load_dotenv

assert os.environ.get("API_KEY") is None
with pytest.raises(KeyError) as missing:
    os.environ["API_KEY"]
assert missing.value.args == ("API_KEY",)
load_dotenv(".env")
assert os.environ["API_KEY"] == "local"
assert os.environ["API_KEY_EXTRA"] == "other"
"""],
        cwd=directory, env={}, check=True, timeout=30,
    )


def probe_bandit_reports_nested_source_findings() -> None:
    directory = Path("security")
    package = directory / "src" / "nested"
    package.mkdir(parents=True)
    target = package / "sample.py"
    target.write_text("answer = 42\n")
    run_tool(directory, "bandit", "-r", "src/")
    target.write_text("answer = 42\nassert answer\n")
    output = run_tool(directory, "bandit", "-r", "src/", expected=1)
    assert "B101" in output and "src/nested/sample.py:2" in output, output


if __name__ == "__main__":
    for probe in (
        probe_unregistered_marker,
        probe_patch_where_used_and_autospec_rejects_wrong_arity,
        probe_called_once_before_awaited_once,
        probe_yield_teardown_scope_and_autouse,
        probe_tmp_path_distinct_paths_and_configured_cleanup,
        probe_parametrize_collected_ids_and_k_selection,
        probe_pyproject_strict_markers_rejects_only_typo,
        probe_coverage_term_missing_reports_unexecuted_lines,
        probe_async_strict_default_and_auto_override_and_config,
        probe_strict_async_fixture_decorator_for_marked_consumer,
        probe_union_annotations_evaluate_at_runtime,
        probe_protocol_accepts_unrelated_implementations,
        probe_only_plain_dataclass_allows_field_assignment,
        probe_explicit_implicit_and_suppressed_exception_chains,
        probe_wraps_preserves_name_doc_and_signature,
        probe_path_composes_and_reads_a_local_file,
        probe_kebab_case_rejects_import_syntax_but_loads_dynamically,
        probe_mutable_default_is_shared_but_none_creates_fresh_lists,
        probe_slots_block_dynamic_attributes_only_without_instance_dict,
        probe_mangled_attributes_keep_separate_names_in_subclasses,
        probe_identity_ignores_overloaded_equality,
        probe_isinstance_accepts_subclasses,
        probe_ruff_sorts_used_imports_with_default_and_f_only_config,
        probe_ruff_formats_and_lints,
        probe_missing_key_raises_until_dotenv_loads_local_values,
        probe_bandit_reports_nested_source_findings,
    ):
        probe()
        print(f"PASS: {probe.__name__}", flush=True)
