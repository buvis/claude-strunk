"""Probe factories that the compat-table ASSERTIONS call."""

import importlib
import sys
import warnings


def _compile_probe(src, label):
    def _probe(side):
        if side == "before":
            try:
                compile(src, "<probe>", "exec")
            except SyntaxError:
                return
            raise AssertionError(f"expected SyntaxError compiling {label}, got none")
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError as e:
            raise AssertionError(
                f"expected compile() to succeed, got SyntaxError: {e}",
            )

    return _probe


def _warns_probe(call, label, until=None):
    """Expect a DeprecationWarning from `call()` on the after side, up to
    (not including) version `until`; expect none otherwise."""

    def _probe(side):
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter("always")
            call()
        warned = any(issubclass(w.category, DeprecationWarning) for w in caught)
        expected = side == "after" and (until is None or sys.version_info[:2] < until)
        if expected and not warned:
            raise AssertionError(f"expected a DeprecationWarning from {label}, got none")
        if warned and not expected:
            raise AssertionError(f"expected no DeprecationWarning from {label}, got one")

    return _probe


def _syntax_warning_probe(src, label):
    """`src` compiles on both sides; it warns with a SyntaxWarning only after."""

    def _probe(side):
        with warnings.catch_warnings(record=True) as caught:
            warnings.simplefilter("always")
            try:
                compile(src, "<probe>", "exec")
            except SyntaxError as e:
                raise AssertionError(
                    f"expected compile() to succeed, got SyntaxError: {e}",
                )
        warned = any(issubclass(w.category, SyntaxWarning) for w in caught)
        if side == "after" and not warned:
            raise AssertionError(f"expected a SyntaxWarning from {label}, got none")
        if side == "before" and warned:
            raise AssertionError(f"expected no SyntaxWarning from {label}, got one")

    return _probe


def _resolve(dotted_path):
    """Resolve 'module:attr' or a bare 'module' to the target object."""
    if ":" in dotted_path:
        module_name, attr = dotted_path.split(":", 1)
        return getattr(importlib.import_module(module_name), attr)
    return importlib.import_module(dotted_path)


def _hasattr_probe(dotted_path, attr, added=True):
    """`added=True`: attr appears at/after the boundary (absent before, present
    after). `added=False`: attr is removed at the boundary (present before,
    absent after)."""

    def _probe(side):
        target = _resolve(dotted_path)
        present = hasattr(target, attr)
        expected_present = (side == "after") == added
        if present != expected_present:
            state = "present" if expected_present else "absent"
            got = "present" if present else "absent"
            raise AssertionError(f"expected {attr} {state}, got {got}")

    return _probe


def _importable_probe(module_name, added=True):
    """Same added/removed semantics as `_hasattr_probe`, for whole modules."""

    def _probe(side):
        try:
            importlib.import_module(module_name)
            present = True
        except ImportError:
            present = False
        expected_present = (side == "after") == added
        if present != expected_present:
            state = "present" if expected_present else "absent"
            got = "present" if present else "absent"
            raise AssertionError(f"expected {module_name} {state}, got {got}")

    return _probe


def _probe_typevar_pep696_default(side):
    import typing

    try:
        typing.TypeVar("_VerifyCompatProbeTV", default=int)
        works = True
    except TypeError:
        works = False
    if side == "before":
        if works:
            raise AssertionError(
                "expected TypeVar(default=...) to raise TypeError, got none",
            )
    elif not works:
        raise AssertionError(
            "expected TypeVar(default=...) to work, got TypeError",
        )


def _throw_3arg():
    def gen():
        try:
            yield
        except ValueError:
            yield

    g = gen()
    next(g)
    g.throw(ValueError, ValueError(), None)


def _tarfile_extract_no_filter():
    import io
    import tarfile
    import tempfile

    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w") as tar:
        info = tarfile.TarInfo("a")
        info.size = 1
        tar.addfile(info, io.BytesIO(b"x"))
    buf.seek(0)
    with tarfile.open(fileobj=buf) as tar, tempfile.TemporaryDirectory() as d:
        tar.extract("a", d)
