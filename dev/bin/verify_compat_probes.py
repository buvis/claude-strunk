#!/usr/bin/env python3
"""Compat-table probe/assertion manifest.

Usage: uv run --python <ver> [--with typing_extensions] \
    dev/bin/verify_compat_probes.py
Reads sys.version_info to decide which assertions apply.

The one optional flag, `--check-table-only`, skips the probe matrix and runs
only the compat-table cross-check below (fast, no `uv`, no interpreter
matrix) - used by the regression tests to prove a table-only edit is caught.
"""

import importlib
import os
import re
import sys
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
        else:
            try:
                compile(src, "<probe>", "exec")
            except SyntaxError as e:
                raise AssertionError(
                    f"expected compile() to succeed, got SyntaxError: {e}"
                )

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
            found = "present" if present else "absent"
            raise AssertionError(f"expected {attr} {state}, found {found}")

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
            found = "present" if present else "absent"
            raise AssertionError(f"expected {module_name} {state}, found {found}")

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
                "expected TypeVar(default=...) to raise TypeError, got none"
            )
    else:
        if not works:
            raise AssertionError(
                "expected TypeVar(default=...) to work, got TypeError"
            )


def _backport_probe(attr):
    """typing_extensions backport probes honor `side` like any other probe:
    if a boundary edit moves the floor past an interpreter where the
    attribute is actually present, that now surfaces as a failure instead of
    staying silently green (the backport exists on every interpreter this
    script targets, so `side == "before"` only triggers on a misconfigured
    boundary)."""

    def _probe(side):
        import typing_extensions

        present = hasattr(typing_extensions, attr)
        expected_present = side == "after"
        if present != expected_present:
            state = "present" if expected_present else "absent"
            found = "present" if present else "absent"
            raise AssertionError(
                f"expected typing_extensions.{attr} {state}, found {found}"
            )

    return _probe


ASSERTIONS = [
    {
        "id": "pep758-except-syntax",
        "row": "Added in 3.14 > New syntax > except A, B:",
        "boundary": (3, 14),
        "subject": "except A, B:",
        "probe": _compile_probe(
            "try:\n    pass\nexcept ValueError, TypeError:\n    pass\n",
            "unparenthesized except",
        ),
    },
    {
        "id": "pep695-type-alias-syntax",
        "row": "Added in 3.12 > New syntax > type X = int",
        "boundary": (3, 12),
        "subject": "type X = int",
        "probe": _compile_probe("type X = int\n", "'type X = int'"),
    },
    {
        "id": "pep695-generic-function-syntax",
        "row": "Added in 3.12 > New syntax > def foo[T](x: T)",
        "boundary": (3, 12),
        "subject": "def foo[T](x: T)",
        "probe": _compile_probe(
            "def foo[T](x: T):\n    pass\n", "'def foo[T](x: T)'"
        ),
    },
    {
        "id": "removed-module-distutils",
        "row": "Removed modules 3.12 > distutils",
        "boundary": (3, 12),
        "subject": "distutils",
        "probe": _importable_probe("distutils", added=False),
    },
    {
        "id": "removed-module-imp",
        "row": "Removed modules 3.12 > imp",
        "boundary": (3, 12),
        "subject": "imp",
        "probe": _importable_probe("imp", added=False),
    },
    {
        "id": "removed-module-asynchat",
        "row": "Removed modules 3.12 > asynchat",
        "boundary": (3, 12),
        "subject": "asynchat",
        "probe": _importable_probe("asynchat", added=False),
    },
    {
        "id": "removed-api-pathlib-link-to",
        "row": "Removed APIs 3.12 > pathlib.Path.link_to",
        "boundary": (3, 12),
        "subject": "pathlib.Path.link_to",
        "probe": _hasattr_probe("pathlib:Path", "link_to", added=False),
    },
    {
        "id": "removed-api-ssl-wrap-socket",
        "row": "Removed APIs 3.12 > ssl.wrap_socket",
        "boundary": (3, 12),
        "subject": "ssl.wrap_socket",
        "probe": _hasattr_probe("ssl", "wrap_socket", added=False),
    },
    {
        "id": "removed-api-configparser-safeconfigparser",
        "row": "Removed APIs 3.12 > configparser.SafeConfigParser",
        "boundary": (3, 12),
        "subject": "configparser.SafeConfigParser",
        "probe": _hasattr_probe("configparser", "SafeConfigParser", added=False),
    },
    {
        "id": "removed-api-unittest-assertequals",
        "row": "Removed APIs 3.12 > unittest.TestCase.assertEquals",
        "boundary": (3, 12),
        "subject": "unittest.TestCase.assertEquals",
        "probe": _hasattr_probe("unittest:TestCase", "assertEquals", added=False),
    },
    {
        "id": "typing-typeis",
        "row": "Added in 3.13 > Typing additions > typing.TypeIs",
        "boundary": (3, 13),
        "subject": "typing.TypeIs",
        "probe": _hasattr_probe("typing", "TypeIs", added=True),
    },
    {
        "id": "typing-readonly",
        "row": "Added in 3.13 > Typing additions > typing.ReadOnly",
        "boundary": (3, 13),
        "subject": "typing.ReadOnly",
        "probe": _hasattr_probe("typing", "ReadOnly", added=True),
    },
    {
        "id": "typevar-pep696-default",
        "row": "Added in 3.13 > Typing additions > PEP 696 TypeVar defaults",
        "boundary": (3, 13),
        "subject": "TypeVar('T', default=int)",
        "probe": _probe_typevar_pep696_default,
    },
    {
        "id": "copy-replace",
        "row": "Added in 3.13 > Typing additions > copy.replace()",
        "boundary": (3, 13),
        "subject": "copy.replace",
        "probe": _hasattr_probe("copy", "replace", added=True),
    },
    {
        "id": "typing-extensions-typeis-backport",
        "row": (
            "Added in 3.13 > Typing additions, pre-3.13 alternative column: "
            "typing_extensions.TypeIs"
        ),
        "boundary": (3, 11),
        "subject": "typing_extensions.TypeIs",
        "probe": _backport_probe("TypeIs"),
    },
    {
        "id": "typing-extensions-readonly-backport",
        "row": (
            "Added in 3.13 > Typing additions, pre-3.13 alternative column: "
            "typing_extensions.ReadOnly"
        ),
        "boundary": (3, 11),
        "subject": "typing_extensions.ReadOnly",
        "probe": _backport_probe("ReadOnly"),
    },
    {
        "id": "removed-pep594-aifc",
        "row": (
            "Removed in 3.13: PEP 594 \"dead battery\" modules, including aifc"
        ),
        "boundary": (3, 13),
        "subject": "aifc",
        "probe": _importable_probe("aifc", added=False),
    },
    {
        "id": "removed-pep594-telnetlib",
        "row": (
            "Removed in 3.13: PEP 594 \"dead battery\" modules, including "
            "telnetlib"
        ),
        "boundary": (3, 13),
        "subject": "telnetlib",
        "probe": _importable_probe("telnetlib", added=False),
    },
    {
        "id": "removed-pep594-crypt",
        "row": (
            "Removed in 3.13: PEP 594 \"dead battery\" modules, including crypt"
        ),
        "boundary": (3, 13),
        "subject": "crypt",
        "probe": _importable_probe("crypt", added=False),
    },
    {
        "id": "removed-lib2to3",
        "row": "Removed in 3.13: lib2to3 / 2to3",
        "boundary": (3, 13),
        "subject": "lib2to3",
        "probe": _importable_probe("lib2to3", added=False),
    },
    {
        "id": "removed-tkinter-tix",
        "row": "Removed in 3.13 > Additional removals > tkinter.tix",
        "boundary": (3, 13),
        "subject": "tkinter.tix",
        "probe": _importable_probe("tkinter.tix", added=False),
    },
    {
        "id": "removed-unittest-makesuite",
        "row": "Removed in 3.13 > Additional removals > unittest.makeSuite",
        "boundary": (3, 13),
        "subject": "unittest.makeSuite",
        "probe": _hasattr_probe("unittest", "makeSuite", added=False),
    },
    {
        "id": "removed-typing-io",
        "row": "Removed in 3.13 > Additional removals > typing.io",
        "boundary": (3, 13),
        "subject": "typing.io",
        "probe": _hasattr_probe("typing", "io", added=False),
    },
    {
        "id": "new-module-annotationlib",
        "row": "Added in 3.14 > New modules > annotationlib",
        "boundary": (3, 14),
        "subject": "annotationlib",
        "probe": _importable_probe("annotationlib", added=True),
    },
    {
        "id": "new-module-compression",
        "row": "Added in 3.14 > New modules > compression",
        "boundary": (3, 14),
        "subject": "compression",
        "probe": _importable_probe("compression", added=True),
    },
    {
        "id": "new-module-string-templatelib",
        "row": "Added in 3.14 > New modules > string.templatelib",
        "boundary": (3, 14),
        "subject": "string.templatelib",
        "probe": _importable_probe("string.templatelib", added=True),
    },
    {
        "id": "removed-ast-bytes",
        "row": "Added in 3.14 > Removed APIs > ast.Bytes",
        "boundary": (3, 14),
        "subject": "ast.Bytes",
        "probe": _hasattr_probe("ast", "Bytes", added=False),
    },
    {
        "id": "removed-pty-master-open",
        "row": "Added in 3.14 > Removed APIs > pty.master_open",
        "boundary": (3, 14),
        "subject": "pty.master_open",
        "probe": _hasattr_probe("pty", "master_open", added=False),
    },
    {
        "id": "removed-sqlite3-version",
        "row": "Added in 3.14 > Removed APIs > sqlite3.version",
        "boundary": (3, 14),
        "subject": "sqlite3.version",
        "probe": _hasattr_probe("sqlite3", "version", added=False),
    },
    {
        "id": "new-module-profiling",
        "row": "Added in 3.15 > New modules > profiling",
        "boundary": (3, 15),
        "subject": "profiling",
        "probe": _importable_probe("profiling", added=True),
    },
    {
        "id": "new-builtin-frozendict",
        "row": "Added in 3.15 > New builtins > frozendict",
        "boundary": (3, 15),
        "subject": "frozendict",
        "probe": _hasattr_probe("builtins", "frozendict", added=True),
    },
    {
        "id": "new-builtin-sentinel",
        "row": "Added in 3.15 > New builtins > sentinel",
        "boundary": (3, 15),
        "subject": "sentinel",
        "probe": _hasattr_probe("builtins", "sentinel", added=True),
    },
    {
        "id": "typing-typeform",
        "row": "Added in 3.15 > Typing additions > typing.TypeForm",
        "boundary": (3, 15),
        "subject": "typing.TypeForm",
        "probe": _hasattr_probe("typing", "TypeForm", added=True),
    },
    {
        "id": "removed-no-type-check-decorator",
        "row": "Removed in 3.15 > Removed APIs > typing.no_type_check_decorator",
        "boundary": (3, 15),
        "subject": "typing.no_type_check_decorator",
        "probe": _hasattr_probe("typing", "no_type_check_decorator", added=False),
    },
]

# Backport claims are intentionally excluded from the strict boundary check:
# their `boundary` is the pre-stdlib floor (3.11, via typing_extensions), but
# the compat table documents them as the "pre-3.X alternative" column of the
# stdlib feature's own section, so the table's heading boundary is the
# stdlib feature's boundary, not the backport's. A weaker existence-only
# check still applies (see `validate_against_compat_table`).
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


def validate_against_compat_table(assertions, table_path):
    """Catch the failure mode this script exists to prevent: a compat-table
    edit (e.g. moving a row to a different version boundary) that the probe
    matrix never notices because nothing cross-checks the two. Returns a
    list of human-readable mismatch descriptions; empty means consistent."""
    table_text = table_path.read_text()
    rows = _parse_compat_table_boundaries(table_text)
    errors = []
    for entry in assertions:
        subject = entry["subject"]
        exact = f"`{subject}`"
        boundaries = {b for b, text in rows if exact in text}
        if not boundaries:
            boundaries = {b for b, text in rows if subject in text}
        if entry["id"] in _BACKPORT_IDS:
            if not boundaries:
                errors.append(
                    f"{entry['id']}: {subject!r} not found anywhere in "
                    f"{table_path}"
                )
            continue
        if not boundaries:
            errors.append(
                f"{entry['id']}: {subject!r} not found in {table_path}"
            )
        elif entry["boundary"][1] not in boundaries:
            errors.append(
                f"{entry['id']}: compat table states boundary(es) "
                f"3.{sorted(boundaries)} for {subject!r}, probe claims "
                f"3.{entry['boundary'][1]}"
            )
    return errors


def _compat_table_path():
    override = os.environ.get("VERIFY_COMPAT_TABLE_PATH")
    return Path(override) if override else DEFAULT_COMPAT_TABLE


if __name__ == "__main__":
    table_errors = validate_against_compat_table(ASSERTIONS, _compat_table_path())
    for line in table_errors:
        print(f"TABLE MISMATCH: {line}")

    if "--check-table-only" in sys.argv[1:]:
        sys.exit(1 if table_errors else 0)

    major_minor = sys.version_info[:2]
    failures = list(table_errors)
    for entry in ASSERTIONS:
        side = "after" if major_minor >= entry["boundary"] else "before"
        try:
            entry["probe"](side)
            print(f"{entry['id']}: ok")
        except Exception as e:
            failures.append(
                f"FAIL {entry['id']} (py{major_minor[0]}.{major_minor[1]}): {e}"
            )
    for line in failures:
        if not line.startswith("TABLE MISMATCH"):
            print(line)
    sys.exit(1 if failures else 0)
