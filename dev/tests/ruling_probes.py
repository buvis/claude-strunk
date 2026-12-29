"""Run from the temporary directory created by rulings.test.sh."""

import asyncio
import re
import subprocess
import sys
from pathlib import Path
from unittest.mock import AsyncMock

import pytest


def run_pytest(directory: Path, *args: str, expected: int = 0) -> str:
    result = subprocess.run(
        [sys.executable, "-I", "-m", "pytest", "-q", "--tb=line", "--color=no", *args],
        cwd=directory,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        timeout=30,
    )
    assert result.returncode == expected, (result.returncode, result.stdout)
    return result.stdout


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
    ):
        probe()
        print(f"PASS: {probe.__name__}", flush=True)
