#!/usr/bin/env python3
"""Compat-table probe/assertion manifest.

Usage: uv run --python <ver> [--with typing_extensions] \
    dev/bin/verify_compat_probes.py
Reads sys.version_info to decide which assertions apply.

Two optional flags. `--check-table-only` skips the probe matrix and runs only
the compat-table cross-check below (it does not depend on the interpreter).
`--table PATH` cross-checks another table file; the regression tests use it.
The release gate never passes `--table`, and no environment variable is read,
so nothing can point the gate at another table.
"""

import argparse
import calendar
import datetime
import importlib
import operator
import re
import sys
import typing
import warnings
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_COMPAT_TABLE = (
    REPO_ROOT / "skills" / "check-python-compat" / "references" / "compat-table.md"
)

_SECTION_RE = re.compile(r"^##\s+(?:Added|Removed) in 3\.(\d+)")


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


# Section keys of `rows`, exactly as `--list-items` prints them.
_S12_SYNTAX = "Added in 3.12 / New syntax"
_S12_MODULES = "Added in 3.12 / Removed modules (existed in 3.11, gone in 3.12)"
_S12_APIS = "Added in 3.12 / Removed APIs (individual symbols, not whole modules)"
_S12_DEPRECATED = "Added in 3.12 / Deprecated in 3.12 (still works but warns)"
_S13_TYPING = "Added in 3.13 / Typing additions"
_S13_REMOVALS = "Removed in 3.13 / Additional removals in 3.13"
_S13_PEP594 = "Removed in 3.13 / PEP 594"
_S14_SYNTAX = "Added in 3.14 / New syntax"
_S14_MODULES = "Added in 3.14 / New modules"
_S14_APIS = "Added in 3.14 / Removed APIs"
_S14_TYPING = "Added in 3.14 / Typing additions"
_S15_MODULES = "Added in 3.15 / New modules"
_S15_BUILTINS = "Added in 3.15 / New builtins"
_S15_TYPING = "Added in 3.15 / Typing additions"
_S15_SYNTAX = "Added in 3.15 / New syntax"
_S15_APIS = "Added in 3.15 / Removed APIs"

ASSERTIONS = [
    {
        "id": "pep758-except-syntax",
        "boundary": (3, 14),
        "subject": "except A, B:",
        "rows": ((_S14_SYNTAX, "`except A, B:` (unparenthesized, no `as` clause) (PEP 758)"),),
        "probe": _compile_probe(
            "try:\n    pass\nexcept ValueError, TypeError:\n    pass\n",
            "unparenthesized except",
        ),
    },
    {
        "id": "pep695-type-alias-syntax",
        "boundary": (3, 12),
        "subject": "type X = int",
        "rows": ((_S12_SYNTAX, "`type X = int` (PEP 695)"),),
        "probe": _compile_probe("type X = int\n", "'type X = int'"),
    },
    {
        "id": "pep695-generic-function-syntax",
        "boundary": (3, 12),
        "subject": "def foo[T](x: T)",
        "rows": ((_S12_SYNTAX, "`def foo[T](x: T)` (PEP 695)"),),
        "probe": _compile_probe(
            "def foo[T](x: T):\n    pass\n",
            "'def foo[T](x: T)'",
        ),
    },
    {
        "id": "fstring-quote-reuse-syntax",
        "boundary": (3, 12),
        "subject": 'f"{",".join(x)}"',
        "rows": ((_S12_SYNTAX, 'f-string quote reuse: `f"{",".join(x)}"`'),),
        "probe": _compile_probe('f"{",".join(x)}"\n', "f-string quote reuse"),
    },
    {
        "id": "calendar-month-constants",
        "boundary": (3, 12),
        "subject": "calendar.JANUARY/FEBRUARY",
        "rows": (),
        "probe": _hasattr_probe("calendar", "JANUARY", added=True),
    },
    {
        "id": "removed-api-importlib-abc-finder",
        "boundary": (3, 12),
        "subject": "importlib.abc.Finder",
        "rows": ((_S12_APIS, "`importlib.abc.Finder`"),),
        "probe": _hasattr_probe("importlib.abc", "Finder", added=False),
    },
    {
        "id": "removed-module-distutils",
        "boundary": (3, 12),
        "subject": "distutils",
        "rows": ((_S12_MODULES, "`distutils`"),),
        "probe": _importable_probe("distutils", added=False),
    },
    {
        "id": "removed-module-imp",
        "boundary": (3, 12),
        "subject": "imp",
        "rows": ((_S12_MODULES, "`imp`"),),
        "probe": _importable_probe("imp", added=False),
    },
    {
        "id": "removed-module-asynchat",
        "boundary": (3, 12),
        "subject": "asynchat",
        "rows": ((_S12_MODULES, "`asynchat`"),),
        "probe": _importable_probe("asynchat", added=False),
    },
    {
        "id": "removed-api-pathlib-link-to",
        "boundary": (3, 12),
        "subject": "pathlib.Path.link_to",
        "rows": ((_S12_APIS, "`pathlib.Path.link_to`"),),
        "probe": _hasattr_probe("pathlib:Path", "link_to", added=False),
    },
    {
        "id": "removed-api-ssl-wrap-socket",
        "boundary": (3, 12),
        "subject": "ssl.wrap_socket",
        "rows": ((_S12_APIS, "`ssl.wrap_socket`"),),
        "probe": _hasattr_probe("ssl", "wrap_socket", added=False),
    },
    {
        "id": "removed-api-configparser-safeconfigparser",
        "boundary": (3, 12),
        "subject": "configparser.SafeConfigParser",
        "rows": ((_S12_APIS, "`configparser.SafeConfigParser`"),),
        "probe": _hasattr_probe("configparser", "SafeConfigParser", added=False),
    },
    {
        "id": "removed-api-unittest-assertequals",
        "boundary": (3, 12),
        "subject": "unittest.TestCase.assertEquals",
        "rows": (
            (
                _S12_APIS,
                "`unittest.TestCase.assertEquals` and the other deprecated aliases: "
                "`assert_`, `assertNotEquals`, `assertAlmostEquals`, "
                "`assertNotAlmostEquals`, `assertRegexpMatches`, "
                "`assertNotRegexpMatches`, `assertRaisesRegexp`, and the "
                "`failUnless*`/`failIf*` family",
            ),
        ),
        "probe": _hasattr_probe("unittest:TestCase", "assertEquals", added=False),
    },
    {
        "id": "typing-typeis",
        "boundary": (3, 13),
        "subject": "typing.TypeIs",
        "rows": ((_S13_TYPING, "`typing.TypeIs` (PEP 742)"),),
        "probe": _hasattr_probe("typing", "TypeIs", added=True),
    },
    {
        "id": "typing-readonly",
        "boundary": (3, 13),
        "subject": "typing.ReadOnly",
        "rows": ((_S13_TYPING, "`typing.ReadOnly` (PEP 705)"),),
        "probe": _hasattr_probe("typing", "ReadOnly", added=True),
    },
    {
        "id": "typevar-pep696-default",
        "boundary": (3, 13),
        "subject": "TypeVar('T', default=int)",
        "rows": ((_S13_TYPING, "PEP 696 TypeVar defaults (`TypeVar('T', default=int)`)"),),
        "probe": _probe_typevar_pep696_default,
    },
    {
        "id": "copy-replace",
        "boundary": (3, 13),
        "subject": "copy.replace()",
        "rows": ((_S13_TYPING, "`copy.replace()`"),),
        "probe": _hasattr_probe("copy", "replace", added=True),
    },
    {
        "id": "typing-extensions-typeis-backport",
        "boundary": (3, 11),
        "subject": "typing_extensions.TypeIs",
        "rows": (),
        "probe": _hasattr_probe("typing_extensions", "TypeIs", added=True),
    },
    {
        "id": "typing-extensions-readonly-backport",
        "boundary": (3, 11),
        "subject": "typing_extensions.ReadOnly",
        "rows": (),
        "probe": _hasattr_probe("typing_extensions", "ReadOnly", added=True),
    },
    {
        "id": "removed-pep594-aifc",
        "boundary": (3, 13),
        "subject": "aifc",
        "rows": ((_S13_PEP594, "aifc"),),
        "probe": _importable_probe("aifc", added=False),
    },
    {
        "id": "removed-pep594-telnetlib",
        "boundary": (3, 13),
        "subject": "telnetlib",
        "rows": ((_S13_PEP594, "telnetlib"),),
        "probe": _importable_probe("telnetlib", added=False),
    },
    {
        "id": "removed-pep594-crypt",
        "boundary": (3, 13),
        "subject": "crypt",
        "rows": ((_S13_PEP594, "crypt"),),
        "probe": _importable_probe("crypt", added=False),
    },
    {
        "id": "removed-lib2to3",
        "boundary": (3, 13),
        "subject": "lib2to3",
        "rows": (),
        "probe": _importable_probe("lib2to3", added=False),
    },
    {
        "id": "removed-tkinter-tix",
        "boundary": (3, 13),
        "subject": "tkinter.tix",
        "rows": ((_S13_REMOVALS, "`tkinter.tix`"),),
        "probe": _importable_probe("tkinter.tix", added=False),
    },
    {
        "id": "removed-unittest-makesuite",
        "boundary": (3, 13),
        "subject": "unittest.makeSuite",
        "rows": ((_S13_REMOVALS, "`unittest.makeSuite`"),),
        "probe": _hasattr_probe("unittest", "makeSuite", added=False),
    },
    {
        "id": "removed-typing-io",
        "boundary": (3, 13),
        "subject": "typing.io",
        "rows": ((_S13_REMOVALS, "`typing.io`"),),
        "probe": _hasattr_probe("typing", "io", added=False),
    },
    {
        "id": "removed-unittest-findtestcases",
        "boundary": (3, 13),
        "subject": "unittest.findTestCases",
        "rows": ((_S13_REMOVALS, "`unittest.findTestCases`"),),
        "probe": _hasattr_probe("unittest", "findTestCases", added=False),
    },
    {
        "id": "removed-unittest-gettestcasenames",
        "boundary": (3, 13),
        "subject": "unittest.getTestCaseNames",
        "rows": ((_S13_REMOVALS, "`unittest.getTestCaseNames`"),),
        "probe": _hasattr_probe("unittest", "getTestCaseNames", added=False),
    },
    {
        "id": "new-module-annotationlib",
        "boundary": (3, 14),
        "subject": "annotationlib",
        "rows": (
            (_S14_MODULES, "`annotationlib`"),
            (
                _S14_TYPING,
                "`annotationlib` with `Format.VALUE`, `Format.FORWARDREF`, "
                "`Format.STRING` for controlled annotation evaluation",
            ),
        ),
        "probe": _importable_probe("annotationlib", added=True),
    },
    {
        "id": "new-module-compression",
        "boundary": (3, 14),
        "subject": "compression",
        "rows": ((_S14_MODULES, "`compression`"),),
        "probe": _importable_probe("compression", added=True),
    },
    {
        "id": "new-module-string-templatelib",
        "boundary": (3, 14),
        "subject": "string.templatelib",
        "rows": ((_S14_MODULES, "`string.templatelib`"),),
        "probe": _importable_probe("string.templatelib", added=True),
    },
    {
        "id": "removed-ast-bytes",
        "boundary": (3, 14),
        "subject": "ast.Bytes",
        "rows": (
            (_S14_APIS, "`ast.Bytes`, `ast.Ellipsis`, `ast.NameConstant`, `ast.Num`, `ast.Str`"),
        ),
        "probe": _hasattr_probe("ast", "Bytes", added=False),
    },
    {
        "id": "removed-pty-master-open",
        "boundary": (3, 14),
        "subject": "pty.master_open",
        "rows": ((_S14_APIS, "`pty.master_open`"),),
        "probe": _hasattr_probe("pty", "master_open", added=False),
    },
    {
        "id": "removed-sqlite3-version",
        "boundary": (3, 14),
        "subject": "sqlite3.version",
        "rows": ((_S14_APIS, "`sqlite3.version`"),),
        "probe": _hasattr_probe("sqlite3", "version", added=False),
    },
    {
        "id": "removed-urllib-fancyurlopener",
        "boundary": (3, 14),
        "subject": "urllib.request.FancyURLopener",
        "rows": (
            (_S14_APIS, "`urllib.request.URLopener`, `urllib.request.FancyURLopener`"),
        ),
        "probe": _hasattr_probe("urllib.request", "FancyURLopener", added=False),
    },
    {
        "id": "removed-importlib-abc-resourcereader",
        "boundary": (3, 14),
        "subject": "importlib.abc.ResourceReader",
        "rows": ((_S14_APIS, "`importlib.abc.ResourceReader`"),),
        "probe": _hasattr_probe("importlib.abc", "ResourceReader", added=False),
    },
    {
        "id": "new-module-profiling",
        "boundary": (3, 15),
        "subject": "profiling",
        "rows": ((_S15_MODULES, "`profiling`"),),
        "probe": _importable_probe("profiling", added=True),
    },
    {
        "id": "new-builtin-frozendict",
        "boundary": (3, 15),
        "subject": "frozendict",
        "rows": ((_S15_BUILTINS, "`frozendict` (immutable dict)"),),
        "probe": _hasattr_probe("builtins", "frozendict", added=True),
    },
    {
        "id": "new-builtin-sentinel",
        "boundary": (3, 15),
        "subject": "sentinel",
        "rows": ((_S15_BUILTINS, "`sentinel` (unique placeholder objects)"),),
        "probe": _hasattr_probe("builtins", "sentinel", added=True),
    },
    {
        "id": "typing-typeform",
        "boundary": (3, 15),
        "subject": "typing.TypeForm",
        "rows": ((_S15_TYPING, "`typing.TypeForm`"),),
        "probe": _hasattr_probe("typing", "TypeForm", added=True),
    },
    {
        "id": "removed-no-type-check-decorator",
        "boundary": (3, 15),
        "subject": "typing.no_type_check_decorator",
        "rows": ((_S15_APIS, "`typing.no_type_check_decorator`"),),
        "probe": _hasattr_probe("typing", "no_type_check_decorator", added=False),
    },
    {
        "id": "removed-ctypes-setpointertype",
        "boundary": (3, 15),
        "subject": "ctypes.SetPointerType",
        "rows": ((_S15_APIS, "`ctypes.SetPointerType`"),),
        "probe": _hasattr_probe("ctypes", "SetPointerType", added=False),
    },
    {
        "id": "removed-module-sre-compile",
        "boundary": (3, 15),
        "subject": "sre_compile",
        "rows": (
            (
                _S15_APIS,
                "`sre_compile`, `sre_constants`, `sre_parse` (modules, deprecated since 3.11)",
            ),
        ),
        "probe": _importable_probe("sre_compile", added=False),
    },
    {
        "id": "pep695-generic-class-syntax",
        "boundary": (3, 12),
        "subject": "class Foo[T]:",
        "rows": ((_S12_SYNTAX, "`class Foo[T]:` (PEP 695)"),),
        "probe": _compile_probe("class Foo[T]:\n    pass\n", "'class Foo[T]:'"),
    },
    {
        "id": "fstring-backslash-syntax",
        "boundary": (3, 12),
        "subject": "f\"{'\\n'.join(x)}\"",
        "rows": ((_S12_SYNTAX, "f-string backslashes: `f\"{'\\n'.join(x)}\"`"),),
        "probe": _compile_probe("f\"{'\\n'.join(x)}\"\n", "f-string backslash"),
    },
    {
        "id": "fstring-nesting-syntax",
        "boundary": (3, 12),
        "subject": 'f"{f"{x}"}"',
        "rows": ((_S12_SYNTAX, 'f-string nesting: `f"{f"{x}"}"`'),),
        "probe": _compile_probe('f"{f"{x}"}"\n', "nested f-string"),
    },
    {
        "id": "fstring-multiline-comment-syntax",
        "boundary": (3, 12),
        "subject": "f-string comments in multiline",
        "rows": ((_S12_SYNTAX, "f-string comments in multiline"),),
        "probe": _compile_probe('f"""{x # c\n}"""\n', "multiline f-string comment"),
    },
    {
        "id": "removed-module-asyncore",
        "boundary": (3, 12),
        "subject": "asyncore",
        "rows": ((_S12_MODULES, "`asyncore`"),),
        "probe": _importable_probe("asyncore", added=False),
    },
    {
        "id": "removed-module-smtpd",
        "boundary": (3, 12),
        "subject": "smtpd",
        "rows": ((_S12_MODULES, "`smtpd`"),),
        "probe": _importable_probe("smtpd", added=False),
    },
    {
        "id": "removed-api-ssl-match-hostname",
        "boundary": (3, 12),
        "subject": "ssl.match_hostname",
        "rows": ((_S12_APIS, "`ssl.match_hostname`"),),
        "probe": _hasattr_probe("ssl", "match_hostname", added=False),
    },
    {
        "id": "removed-api-locale-format",
        "boundary": (3, 12),
        "subject": "locale.format",
        "rows": ((_S12_APIS, "`locale.format`"),),
        "probe": _hasattr_probe("locale", "format", added=False),
    },
    {
        "id": "removed-api-pkgutil-impimporter",
        "boundary": (3, 12),
        "subject": "pkgutil.ImpImporter",
        "rows": ((_S12_APIS, "`pkgutil.ImpImporter`"),),
        "probe": _hasattr_probe("pkgutil", "ImpImporter", added=False),
    },
    {
        "id": "deprecated-datetime-utcnow",
        "boundary": (3, 12),
        "subject": "datetime.utcnow()",
        "rows": ((_S12_DEPRECATED, "`datetime.utcnow()`"),),
        "probe": _warns_probe(datetime.datetime.utcnow, "datetime.datetime.utcnow()"),
    },
    {
        "id": "deprecated-datetime-utcfromtimestamp",
        "boundary": (3, 12),
        "subject": "datetime.utcfromtimestamp(ts)",
        "rows": ((_S12_DEPRECATED, "`datetime.utcfromtimestamp(ts)`"),),
        "probe": _warns_probe(
            lambda: datetime.datetime.utcfromtimestamp(0),
            "datetime.datetime.utcfromtimestamp(0)",
        ),
    },
    {
        "id": "deprecated-typing-bytestring",
        "boundary": (3, 12),
        "subject": "typing.ByteString",
        "rows": ((_S12_DEPRECATED, "`typing.ByteString`"),),
        "probe": _warns_probe(
            lambda: isinstance(b"", typing.ByteString),
            "isinstance(b'', typing.ByteString)",
        ),
    },
    {
        "id": "deprecated-calendar-january",
        "boundary": (3, 12),
        "subject": "calendar.January/February",
        "rows": ((_S12_DEPRECATED, "`calendar.January/February`"),),
        "probe": _warns_probe(lambda: calendar.January, "calendar.January"),
    },
    {
        "id": "deprecated-bool-invert",
        "boundary": (3, 12),
        "subject": "~True",
        "rows": ((_S12_DEPRECATED, "`~True` (bitwise invert bool)"),),
        "probe": _warns_probe(lambda: operator.invert(True), "operator.invert(True)"),
    },
    {
        "id": "deprecated-gen-throw-3arg",
        "boundary": (3, 12),
        "subject": "gen.throw(typ, val, tb)",
        "rows": ((_S12_DEPRECATED, "`gen.throw(typ, val, tb)` 3-arg"),),
        "probe": _warns_probe(_throw_3arg, "a 3-arg gen.throw()"),
    },
    {
        "id": "deprecated-tarfile-extract-no-filter",
        "boundary": (3, 12),
        "subject": "tarfile.extract()",
        "rows": ((_S12_DEPRECATED, "`tarfile.extract()` without filter"),),
        "probe": _warns_probe(
            _tarfile_extract_no_filter,
            "tarfile extract() without a filter",
            until=(3, 14),
        ),
    },
    {
        "id": "tstring-syntax",
        "boundary": (3, 14),
        "subject": 't"..."',
        "rows": (
            (
                _S14_SYNTAX,
                '`t"..."` template strings (PEP 750) \u2014 `t` prefix returns '
                "`string.templatelib.Template` preserving static parts and "
                "interpolations separately",
            ),
        ),
        "probe": _compile_probe('t"..."\n', "a t-string"),
    },
    {
        "id": "pep765-finally-syntax-warning",
        "boundary": (3, 14),
        "subject": "finally",
        "rows": (
            (
                _S14_SYNTAX,
                "`SyntaxWarning` for `return`/`break`/`continue` leaving a "
                "`finally` block (PEP 765)",
            ),
        ),
        "probe": _syntax_warning_probe(
            "def f():\n    try:\n        pass\n    finally:\n        return\n",
            "return in finally",
        ),
    },
    {
        "id": "new-module-compression-zstd",
        "boundary": (3, 14),
        "subject": "compression.zstd",
        "rows": ((_S14_MODULES, "`compression.zstd`"),),
        "probe": _importable_probe("compression.zstd", added=True),
    },
    {
        "id": "new-module-concurrent-interpreters",
        "boundary": (3, 14),
        "subject": "concurrent.interpreters",
        "rows": ((_S14_MODULES, "`concurrent.interpreters`"),),
        "probe": _importable_probe("concurrent.interpreters", added=True),
    },
    {
        "id": "removed-ast-constant-n",
        "boundary": (3, 14),
        "subject": "ast.Constant.n",
        "rows": ((_S14_APIS, "`ast.Constant.n`, `ast.Constant.s`"),),
        "probe": _hasattr_probe("ast:Constant", "n", added=False),
    },
    {
        "id": "removed-asyncio-child-watcher",
        "boundary": (3, 14),
        "subject": "AbstractChildWatcher",
        "rows": (
            (
                _S14_APIS,
                "`asyncio` child watcher API (`AbstractChildWatcher`, "
                "`FastChildWatcher`, `PidfdChildWatcher`, `SafeChildWatcher`, "
                "`ThreadedChildWatcher`, `get_child_watcher()`, "
                "`set_child_watcher()`)",
            ),
        ),
        "probe": _hasattr_probe("asyncio", "AbstractChildWatcher", added=False),
    },
    {
        "id": "removed-pkgutil-get-loader",
        "boundary": (3, 14),
        "subject": "pkgutil.get_loader()",
        "rows": ((_S14_APIS, "`pkgutil.get_loader()`, `pkgutil.find_loader()`"),),
        "probe": _hasattr_probe("pkgutil", "get_loader", added=False),
    },
    {
        "id": "removed-configparser-legacyinterpolation",
        "boundary": (3, 13),
        "subject": "configparser.LegacyInterpolation",
        "rows": ((_S13_REMOVALS, "`configparser.LegacyInterpolation`"),),
        "probe": _hasattr_probe("configparser", "LegacyInterpolation", added=False),
    },
    {
        "id": "removed-locale-resetlocale",
        "boundary": (3, 13),
        "subject": "locale.resetlocale",
        "rows": ((_S13_REMOVALS, "`locale.resetlocale`"),),
        "probe": _hasattr_probe("locale", "resetlocale", added=False),
    },
    {
        "id": "removed-re-template",
        "boundary": (3, 13),
        "subject": "re.template",
        "rows": ((_S13_REMOVALS, "`re.template`"),),
        "probe": _hasattr_probe("re", "template", added=False),
    },
    {
        "id": "lazy-import-syntax",
        "boundary": (3, 15),
        "subject": "lazy import os",
        "rows": ((_S15_SYNTAX, "lazy import (`lazy import os`)"),),
        "probe": _compile_probe("lazy import os\n", "'lazy import os'"),
    },
    {
        "id": "comprehension-unpacking-syntax",
        "boundary": (3, 15),
        "subject": "[*x for x in xs]",
        "rows": ((_S15_SYNTAX, "unpacking in comprehensions (`[*x for x in xs]`)"),),
        "probe": _compile_probe("[*x for x in xs]\n", "'[*x for x in xs]'"),
    },
    {
        "id": "removed-http-server-cgihttprequesthandler",
        "boundary": (3, 15),
        "subject": "http.server.CGIHTTPRequestHandler",
        "rows": ((_S15_APIS, "`http.server.CGIHTTPRequestHandler`"),),
        "probe": _hasattr_probe("http.server", "CGIHTTPRequestHandler", added=False),
    },
    {
        "id": "removed-platform-java-ver",
        "boundary": (3, 15),
        "subject": "platform.java_ver",
        "rows": ((_S15_APIS, "`platform.java_ver`"),),
        "probe": _hasattr_probe("platform", "java_ver", added=False),
    },
    *[
        {
            "id": f"removed-pep594-{name}",
            "boundary": (3, 13),
            "subject": name,
            "rows": ((_S13_PEP594, name),),
            "probe": _importable_probe(name, added=False),
        }
        for name in (
            "audioop", "cgi", "cgitb", "chunk", "imghdr", "mailcap",
            "nntplib", "pipes", "sndhdr", "sunau", "uu", "xdrlib",
        )
    ],
]

# Backport claims are intentionally excluded from the boundary check: their
# `boundary` is the pre-stdlib floor (3.11, via typing_extensions), but the
# compat table documents them as the "pre-3.X alternative" column of the
# stdlib feature's own section, so the table's heading boundary is the
# stdlib feature's boundary, not the backport's. The existence check still
# applies (see `validate_against_compat_table`).
_BACKPORT_IDS = {
    "typing-extensions-typeis-backport",
    "typing-extensions-readonly-backport",
}


def _parse_compat_table_boundaries(table_text):
    """Map each non-heading line to the version boundary of the nearest
    preceding `## Added/Removed in 3.N` heading, for cross-checking
    ASSERTIONS against the compat table the release gate is meant to
    validate against."""
    boundary = None
    rows = []
    for line in table_text.splitlines():
        m = _SECTION_RE.match(line)
        if m:
            boundary = int(m.group(1))
            continue
        stripped = line.strip()
        if boundary is not None and stripped:
            rows.append((boundary, stripped))
    return rows


def parse_table_items(table_text):
    """Return stable (section, first-cell) identities for table rows and PEP 594 modules."""
    items = []
    major_section = None
    subsection = None
    in_table = False
    header = False
    for line in table_text.splitlines():
        if line.startswith("## "):
            major_section = line[3:].split(" (", 1)[0]
            subsection = None
            in_table = header = False
        elif line.startswith("### "):
            subsection = line[4:]
            in_table = header = False
        elif line.startswith("|"):
            if not in_table:
                in_table = header = True
            elif header and re.match(r"^\|\s*[-:]+", line):
                header = False
            elif not header:
                cells = re.split(r"(?<!\\)\|", line.strip().strip("|"))
                items.append((f"{major_section} / {subsection}", cells[0].strip()))
        else:
            in_table = header = False
    for match in re.finditer(r'^PEP 594 "dead battery" modules: (.*)$', table_text, re.M):
        items.extend(
            ("Removed in 3.13 / PEP 594", name)
            for name in re.findall(r"`([^`]+)`", match.group(1))
        )
    return items


_BEHAVIOR_REASON = (
    "behavior row: excluded from probes by the PRD 00015 scope decision; "
    "to probe it, write a probe that observes the stated behavior on both "
    "sides of the boundary and drop this exemption"
)
_BUILD_DEPENDENT_REASON = (
    "build-dependent module, absent on uv CPython 3.11.18 and 3.12.16 for "
    "macOS (checked 2026-12-30), so local absence cannot prove the 3.13 removal"
)

# Table items with no probe, each with a one-line reason (PRD 00015).
EXEMPT_ITEMS = {
    **{
        (section, label): _BEHAVIOR_REASON
        for section, labels in (
            (
                "Added in 3.12 / Behavioral differences",
                (
                    "`isinstance()` with runtime protocols",
                    "Comprehension in traceback",
                    "`locals()` in comprehension",
                    "`__set_name__` exception",
                    r'Invalid escape `"\d"`',
                ),
            ),
            (
                "Added in 3.14 / Behavioral changes",
                (
                    "Annotations evaluation",
                    "`asyncio.get_event_loop()` with no current loop",
                    "`multiprocessing` default start method on Linux/non-macOS Unix",
                    "`ProcessPoolExecutor` default start method (Linux/non-macOS Unix)",
                    "`functools.partial` in class body",
                    "`typing.Union` / `types.UnionType` identity",
                    "`repr(Union[int, str])`",
                ),
            ),
        )
        for label in labels
    },
    (_S12_DEPRECATED, "`typing.Hashable`"): (
        "documentation-only deprecation: no DeprecationWarning on attribute "
        "access or isinstance on uv CPython 3.12.16 to 3.15.2 (checked 2026-12-30)"
    ),
    (_S12_DEPRECATED, "`typing.Sized`"): (
        "documentation-only deprecation: no DeprecationWarning on attribute "
        "access or isinstance on uv CPython 3.12.16 to 3.15.2 (checked 2026-12-30)"
    ),
    (_S12_DEPRECATED, "`sys.last_type/value/traceback`"): (
        "documentation-only deprecation: sys has no module __getattr__, and "
        "reading sys.last_type after an error in python -i -I raises no warning "
        'under simplefilter("error") on 3.12.16 and 3.15.2 (checked 2026-12-30)'
    ),
    (_S12_DEPRECATED, "`shutil.rmtree(onerror=...)`"): (
        "documentation-only deprecation: no DeprecationWarning when onerror is "
        "passed or called, and the shutil.rmtree source has no warn call, on "
        "3.12.16 to 3.15.2 (checked 2026-12-30)"
    ),
    **{
        (_S13_PEP594, name): _BUILD_DEPENDENT_REASON
        for name in ("msilib", "nis", "ossaudiodev", "spwd")
    },
}


def _row_line(item, reason):
    return f"row[{item[0]}|{item[1]}]: {reason}"


def validate_row_coverage(assertions, exempt, table_path):
    """Check that every table item has a probe or an exemption, and that
    every probe row names a table item whose first cell carries the
    probe's subject."""
    listed = parse_table_items(table_path.read_text())
    items = set(listed)
    keyless = []
    found = set()
    probed = set()
    for entry in assertions:
        if "rows" not in entry:
            keyless.append(f"probe {entry['id']} has no rows list")
            continue
        subject = entry["subject"]
        for item in entry["rows"]:
            if item not in items:
                found.add((*item, f"probe {entry['id']} names no table item"))
            elif f"`{subject}`" in item[1] or subject == item[1]:
                probed.add(item)
            else:
                found.add(
                    (*item, f"probe {entry['id']} subject {subject} is not in the first cell"),
                )
    for item in items:
        if item in probed and item in exempt:
            found.add((*item, "exemption is stale; item is probed"))
        elif item not in probed and item not in exempt:
            found.add((*item, "item has no probe or exemption"))
        if listed.count(item) > 1:
            found.add((*item, "duplicate item"))
    return sorted(keyless) + [_row_line(f[:2], f[2]) for f in sorted(found)]


def validate_exemptions(exempt, items):
    """Check that every exemption names a table item and has a one-line reason."""
    found = set()
    for item, reason in exempt.items():
        if item not in items:
            found.add((*item, "exemption is stale; names no table item"))
        if not isinstance(reason, str) or not reason.strip() or "\n" in reason or "\r" in reason:
            found.add((*item, "exemption reason must be one nonblank line"))
    return [_row_line(f[:2], f[2]) for f in sorted(found)]


def validate_against_compat_table(assertions, table_path):
    """Catch the failure mode this script exists to prevent: a compat-table
    edit (e.g. moving a row to a different version boundary) that the probe
    matrix never notices because nothing cross-checks the two. Returns a
    list of human-readable mismatch descriptions; empty means consistent.

    The subject must appear in the table as an exact backticked token, or as
    the whole stripped first cell of a table row, and every section that
    holds it must carry the probe's boundary: a row that
    moved fails even when a note elsewhere still names the subject."""
    rows = _parse_compat_table_boundaries(table_path.read_text())
    errors = []
    for entry in assertions:
        token = f"`{entry['subject']}`"
        boundaries = {
            b
            for b, text in rows
            if token in text
            or (
                text.startswith("|")
                and re.split(r"(?<!\\)\|", text.strip().strip("|"))[0].strip()
                == entry["subject"]
            )
        }
        expected = entry["boundary"][1]
        if not boundaries:
            errors.append(f"{entry['id']}: {token} not found in {table_path}")
        elif entry["id"] not in _BACKPORT_IDS and boundaries != {expected}:
            stated = ", ".join(f"3.{b}" for b in sorted(boundaries))
            errors.append(
                f"{entry['id']}: compat table states {stated} for {token}, "
                f"probe claims 3.{expected}",
            )
    return errors


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Compat-table probes and table cross-check.")
    parser.add_argument("--check-table-only", action="store_true")
    parser.add_argument("--list-items", action="store_true")
    parser.add_argument("--table", type=Path, default=DEFAULT_COMPAT_TABLE)
    args = parser.parse_args()
    if args.list_items:
        for section, label in parse_table_items(args.table.read_text()):
            print(f"{section}\t{label}")
        sys.exit(0)
    table_errors = (
        validate_against_compat_table(ASSERTIONS, args.table)
        + validate_row_coverage(ASSERTIONS, EXEMPT_ITEMS, args.table)
        + validate_exemptions(EXEMPT_ITEMS, parse_table_items(args.table.read_text()))
    )
    for line in table_errors:
        print(f"TABLE MISMATCH: {line}")

    if args.check_table_only:
        sys.exit(1 if table_errors else 0)

    major_minor = sys.version_info[:2]
    failed = bool(table_errors)
    for entry in ASSERTIONS:
        side = "after" if major_minor >= entry["boundary"] else "before"
        try:
            # A probe of a deprecated name warns on the versions that still
            # have it; the warning is not the claim under test.
            with warnings.catch_warnings():
                warnings.simplefilter("ignore")
                entry["probe"](side)
            print(f"{entry['id']}: ok")
        except Exception as e:
            failed = True
            print(f"FAIL {entry['id']} (py{major_minor[0]}.{major_minor[1]}): {e}")
    sys.exit(1 if failed else 0)
