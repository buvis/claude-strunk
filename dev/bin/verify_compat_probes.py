#!/usr/bin/env python3
"""Compat-table probe/assertion manifest.

Usage: uv run --python <ver> [--with typing_extensions] \
    dev/bin/verify_compat_probes.py
No CLI args. Reads sys.version_info to decide which assertions apply.
"""

import sys


def _probe_pep758_except_syntax(side):
    src = "try:\n    pass\nexcept ValueError, TypeError:\n    pass\n"
    if side == "before":
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError:
            return
        raise AssertionError(
            "expected SyntaxError compiling unparenthesized except, got none"
        )
    else:
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError as e:
            raise AssertionError(
                f"expected compile() to succeed, got SyntaxError: {e}"
            )


def _probe_pep695_type_alias_syntax(side):
    src = "type X = int\n"
    if side == "before":
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError:
            return
        raise AssertionError(
            "expected SyntaxError compiling 'type X = int', got none"
        )
    else:
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError as e:
            raise AssertionError(
                f"expected compile() to succeed, got SyntaxError: {e}"
            )


def _probe_pep695_generic_function_syntax(side):
    src = "def foo[T](x: T):\n    pass\n"
    if side == "before":
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError:
            return
        raise AssertionError(
            "expected SyntaxError compiling 'def foo[T](x: T)', got none"
        )
    else:
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError as e:
            raise AssertionError(
                f"expected compile() to succeed, got SyntaxError: {e}"
            )


def _hasattr_probe(get_target, attr):
    def _probe(side):
        target = get_target()
        present = hasattr(target, attr)
        if side == "before":
            if present:
                raise AssertionError(f"expected {attr} absent, found present")
        else:
            if not present:
                raise AssertionError(f"expected {attr} present, found absent")

    return _probe


def _importable_probe(module_name):
    def _probe(side):
        try:
            __import__(module_name)
            present = True
        except ImportError:
            present = False
        if side == "before":
            if present:
                raise AssertionError(f"expected {module_name} absent, found present")
        else:
            if not present:
                raise AssertionError(f"expected {module_name} present, found absent")

    return _probe


def _hasattr_removed_probe(get_target, attr):
    def _probe(side):
        target = get_target()
        present = hasattr(target, attr)
        if side == "before":
            if not present:
                raise AssertionError(f"expected {attr} present, found absent")
        else:
            if present:
                raise AssertionError(f"expected {attr} absent, found present")

    return _probe


def _importable_removed_probe(module_name):
    def _probe(side):
        try:
            __import__(module_name)
            present = True
        except ImportError:
            present = False
        if side == "before":
            if not present:
                raise AssertionError(f"expected {module_name} present, found absent")
        else:
            if present:
                raise AssertionError(f"expected {module_name} absent, found present")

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


def _probe_typing_extensions_typeis_backport(side):
    import typing_extensions

    if not hasattr(typing_extensions, "TypeIs"):
        raise AssertionError(
            "expected typing_extensions.TypeIs present on all interpreters, "
            "found absent"
        )


def _probe_typing_extensions_readonly_backport(side):
    import typing_extensions

    if not hasattr(typing_extensions, "ReadOnly"):
        raise AssertionError(
            "expected typing_extensions.ReadOnly present on all interpreters, "
            "found absent"
        )


def _get_typing():
    import typing

    return typing


def _get_copy():
    import copy

    return copy


def _get_pathlib_path():
    import pathlib

    return pathlib.Path


def _get_ssl():
    import ssl

    return ssl


def _get_configparser():
    import configparser

    return configparser


def _get_unittest_testcase():
    import unittest

    return unittest.TestCase


def _get_unittest():
    import unittest

    return unittest


def _get_ast():
    import ast

    return ast


def _get_pty():
    import pty

    return pty


def _get_sqlite3():
    import sqlite3

    return sqlite3


def _get_builtins():
    import builtins

    return builtins


ASSERTIONS = [
    {
        "id": "pep758-except-syntax",
        "row": "Added in 3.14 > New syntax > except A, B:",
        "boundary": (3, 14),
        "probe": _probe_pep758_except_syntax,
    },
    {
        "id": "pep695-type-alias-syntax",
        "row": "Added in 3.12 > New syntax > type X = int",
        "boundary": (3, 12),
        "probe": _probe_pep695_type_alias_syntax,
    },
    {
        "id": "pep695-generic-function-syntax",
        "row": "Added in 3.12 > New syntax > def foo[T](x: T)",
        "boundary": (3, 12),
        "probe": _probe_pep695_generic_function_syntax,
    },
    {
        "id": "removed-module-distutils",
        "row": "Removed modules 3.12 > distutils",
        "boundary": (3, 12),
        "probe": _importable_removed_probe("distutils"),
    },
    {
        "id": "removed-module-imp",
        "row": "Removed modules 3.12 > imp",
        "boundary": (3, 12),
        "probe": _importable_removed_probe("imp"),
    },
    {
        "id": "removed-module-asynchat",
        "row": "Removed modules 3.12 > asynchat",
        "boundary": (3, 12),
        "probe": _importable_removed_probe("asynchat"),
    },
    {
        "id": "removed-api-pathlib-link-to",
        "row": "Removed APIs 3.12 > pathlib.Path.link_to",
        "boundary": (3, 12),
        "probe": _hasattr_removed_probe(_get_pathlib_path, "link_to"),
    },
    {
        "id": "removed-api-ssl-wrap-socket",
        "row": "Removed APIs 3.12 > ssl.wrap_socket",
        "boundary": (3, 12),
        "probe": _hasattr_removed_probe(_get_ssl, "wrap_socket"),
    },
    {
        "id": "removed-api-configparser-safeconfigparser",
        "row": "Removed APIs 3.12 > configparser.SafeConfigParser",
        "boundary": (3, 12),
        "probe": _hasattr_removed_probe(_get_configparser, "SafeConfigParser"),
    },
    {
        "id": "removed-api-unittest-assertequals",
        "row": "Removed APIs 3.12 > unittest.TestCase.assertEquals",
        "boundary": (3, 12),
        "probe": _hasattr_removed_probe(_get_unittest_testcase, "assertEquals"),
    },
    {
        "id": "typing-typeis",
        "row": "Added in 3.13 > Typing additions > typing.TypeIs",
        "boundary": (3, 13),
        "probe": _hasattr_probe(_get_typing, "TypeIs"),
    },
    {
        "id": "typing-readonly",
        "row": "Added in 3.13 > Typing additions > typing.ReadOnly",
        "boundary": (3, 13),
        "probe": _hasattr_probe(_get_typing, "ReadOnly"),
    },
    {
        "id": "typevar-pep696-default",
        "row": "Added in 3.13 > Typing additions > PEP 696 TypeVar defaults",
        "boundary": (3, 13),
        "probe": _probe_typevar_pep696_default,
    },
    {
        "id": "copy-replace",
        "row": "Added in 3.13 > Typing additions > copy.replace()",
        "boundary": (3, 13),
        "probe": _hasattr_probe(_get_copy, "replace"),
    },
    {
        "id": "typing-extensions-typeis-backport",
        "row": (
            "Added in 3.13 > Typing additions, pre-3.13 alternative column: "
            "typing_extensions.TypeIs"
        ),
        "boundary": (3, 11),
        "probe": _probe_typing_extensions_typeis_backport,
    },
    {
        "id": "typing-extensions-readonly-backport",
        "row": (
            "Added in 3.13 > Typing additions, pre-3.13 alternative column: "
            "typing_extensions.ReadOnly"
        ),
        "boundary": (3, 11),
        "probe": _probe_typing_extensions_readonly_backport,
    },
    {
        "id": "removed-pep594-aifc",
        "row": (
            "Removed in 3.13: PEP 594 \"dead battery\" modules, including aifc"
        ),
        "boundary": (3, 13),
        "probe": _importable_removed_probe("aifc"),
    },
    {
        "id": "removed-pep594-telnetlib",
        "row": (
            "Removed in 3.13: PEP 594 \"dead battery\" modules, including "
            "telnetlib"
        ),
        "boundary": (3, 13),
        "probe": _importable_removed_probe("telnetlib"),
    },
    {
        "id": "removed-pep594-crypt",
        "row": (
            "Removed in 3.13: PEP 594 \"dead battery\" modules, including crypt"
        ),
        "boundary": (3, 13),
        "probe": _importable_removed_probe("crypt"),
    },
    {
        "id": "removed-lib2to3",
        "row": "Removed in 3.13: lib2to3 / 2to3",
        "boundary": (3, 13),
        "probe": _importable_removed_probe("lib2to3"),
    },
    {
        "id": "removed-tkinter-tix",
        "row": "Removed in 3.13 > Additional removals > tkinter.tix",
        "boundary": (3, 13),
        "probe": _importable_removed_probe("tkinter.tix"),
    },
    {
        "id": "removed-unittest-makesuite",
        "row": "Removed in 3.13 > Additional removals > unittest.makeSuite",
        "boundary": (3, 13),
        "probe": _hasattr_removed_probe(_get_unittest, "makeSuite"),
    },
    {
        "id": "removed-typing-io",
        "row": "Removed in 3.13 > Additional removals > typing.io",
        "boundary": (3, 13),
        "probe": _hasattr_removed_probe(_get_typing, "io"),
    },
    {
        "id": "new-module-annotationlib",
        "row": "Added in 3.14 > New modules > annotationlib",
        "boundary": (3, 14),
        "probe": _importable_probe("annotationlib"),
    },
    {
        "id": "new-module-compression",
        "row": "Added in 3.14 > New modules > compression",
        "boundary": (3, 14),
        "probe": _importable_probe("compression"),
    },
    {
        "id": "new-module-string-templatelib",
        "row": "Added in 3.14 > New modules > string.templatelib",
        "boundary": (3, 14),
        "probe": _importable_probe("string.templatelib"),
    },
    {
        "id": "removed-ast-bytes",
        "row": "Added in 3.14 > Removed APIs > ast.Bytes",
        "boundary": (3, 14),
        "probe": _hasattr_removed_probe(_get_ast, "Bytes"),
    },
    {
        "id": "removed-pty-master-open",
        "row": "Added in 3.14 > Removed APIs > pty.master_open",
        "boundary": (3, 14),
        "probe": _hasattr_removed_probe(_get_pty, "master_open"),
    },
    {
        "id": "removed-sqlite3-version",
        "row": "Added in 3.14 > Removed APIs > sqlite3.version",
        "boundary": (3, 14),
        "probe": _hasattr_removed_probe(_get_sqlite3, "version"),
    },
    {
        "id": "new-module-profiling",
        "row": "Added in 3.15 > New modules > profiling",
        "boundary": (3, 15),
        "probe": _importable_probe("profiling"),
    },
    {
        "id": "new-builtin-frozendict",
        "row": "Added in 3.15 > New builtins > frozendict",
        "boundary": (3, 15),
        "probe": _hasattr_probe(_get_builtins, "frozendict"),
    },
    {
        "id": "new-builtin-sentinel",
        "row": "Added in 3.15 > New builtins > sentinel",
        "boundary": (3, 15),
        "probe": _hasattr_probe(_get_builtins, "sentinel"),
    },
    {
        "id": "typing-typeform",
        "row": "Added in 3.15 > Typing additions > typing.TypeForm",
        "boundary": (3, 15),
        "probe": _hasattr_probe(_get_typing, "TypeForm"),
    },
    {
        "id": "removed-no-type-check-decorator",
        "row": "Removed in 3.15 > Removed APIs > typing.no_type_check_decorator",
        "boundary": (3, 15),
        "probe": _hasattr_removed_probe(_get_typing, "no_type_check_decorator"),
    },
]


if __name__ == "__main__":
    major_minor = sys.version_info[:2]
    failures = []
    for entry in ASSERTIONS:
        side = "after" if major_minor >= entry["boundary"] else "before"
        try:
            entry["probe"](side)
            print(f"{entry['id']}: ok")
        except AssertionError as e:
            failures.append(
                f"FAIL {entry['id']} (py{major_minor[0]}.{major_minor[1]}): {e}"
            )
    for line in failures:
        print(line)
    sys.exit(1 if failures else 0)
