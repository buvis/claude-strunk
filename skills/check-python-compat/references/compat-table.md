# Python 3.11–3.15 Compatibility Table

Verified against Python 3.15, 2026-12-13. Python 3.11 reaches end-of-life in October 2027 and remains the correct floor until then.

Sources:
docs.python.org/3/whatsnew/3.12.html
docs.python.org/3/whatsnew/3.13.html
docs.python.org/3/whatsnew/3.14.html
docs.python.org/3/whatsnew/3.15.html
peps.python.org/pep-0594/
peps.python.org/pep-0696/
peps.python.org/pep-0705/
peps.python.org/pep-0742/
peps.python.org/pep-0758/

## Added in 3.12 (unavailable on 3.11)

### New syntax
| Feature | 3.11 alternative |
|---------|----------------------|
| `type X = int` (PEP 695) | `X: TypeAlias = int` |
| `def foo[T](x: T)` (PEP 695) | explicit `TypeVar` |
| `class Foo[T]:` (PEP 695) | explicit `TypeVar` + `Generic[T]` |
| f-string quote reuse: `f"{",".join(x)}"` | use different quotes (`f"{','.join(x)}"`) or variables |
| f-string backslashes: `f"{'\n'.join(x)}"` | assign to variable first |
| f-string nesting: `f"{f"{x}"}"` | avoid nesting |
| f-string comments in multiline | not allowed |

### Removed modules (existed in 3.11, gone in 3.12)
| Module | Alternative |
|--------|------------|
| `distutils` | `setuptools` |
| `asynchat` | `asyncio` |
| `asyncore` | `asyncio` |
| `imp` | `importlib` |
| `smtpd` | `aiosmtpd` |

### Removed APIs (individual symbols, not whole modules)
| Removed | Alternative |
|---------|------------|
| `unittest.TestCase.assertEquals` and the other deprecated aliases: `assert_`, `assertNotEquals`, `assertAlmostEquals`, `assertNotAlmostEquals`, `assertRegexpMatches`, `assertNotRegexpMatches`, `assertRaisesRegexp`, and the `failUnless*`/`failIf*` family | use `assertEqual`, `assertTrue`, `assertFalse`, `assertRegex`, `assertRaisesRegex` and the other canonical names |
| `configparser.SafeConfigParser` | `configparser.ConfigParser` |
| `ssl.wrap_socket` | `ssl.SSLContext.wrap_socket` |
| `ssl.match_hostname` | handled automatically by `SSLContext` when `check_hostname=True` |
| `locale.format` | `locale.format_string` |
| `pkgutil.ImpImporter` | `importlib.machinery.PathFinder.find_spec(name, [directory])` to search one directory; `importlib.util.find_spec(name)` for an ordinary lookup |
| `importlib.abc.Finder` | `importlib.abc.MetaPathFinder` or `importlib.abc.PathEntryFinder` |
| `pathlib.Path.link_to` | `pathlib.Path.hardlink_to` (receiver and argument are reversed: `existing.link_to(new)` becomes `new.hardlink_to(existing)`, called on the new path with the existing file as the argument) |

### Deprecated in 3.12 (still works but warns)

An alternative marked "3.12+ only" does not exist on 3.11: keep the old form there, or gate on `sys.version_info >= (3, 12)`.

| Feature | Alternative |
|---------|------------|
| `datetime.utcnow()` | `datetime.now(tz=UTC)` |
| `datetime.utcfromtimestamp(ts)` | `datetime.fromtimestamp(ts, tz=UTC)` |
| `typing.Hashable` | `collections.abc.Hashable` |
| `typing.Sized` | `collections.abc.Sized` |
| `typing.ByteString` | `bytes \| bytearray` |
| `sys.last_type/value/traceback` | `sys.last_exc` (3.12+ only; on 3.11 read `sys.last_value`) |
| `calendar.January/February` | `calendar.JANUARY/FEBRUARY` (3.12+ only; on 3.11 use the numbers `1` and `2`) |
| `~True` (bitwise invert bool) | `not True` |
| `gen.throw(typ, val, tb)` 3-arg | `gen.throw(exception)` |
| `shutil.rmtree(onerror=...)` | `shutil.rmtree(onexc=...)` (3.12+ only; on 3.11 keep `onerror=`) |
| `tarfile.extract()` without filter | specify `filter='data'` (needs 3.11.4 or later: 3.11.0 to 3.11.3 have no `filter` argument) |

### Behavioral differences
| Behavior | 3.11 | 3.12 |
|----------|-----------|------|
| `isinstance()` with runtime protocols | calls `hasattr`/descriptors | uses `getattr_static` |
| Comprehension in traceback | separate frame | inlined |
| `locals()` in comprehension | only comprehension vars | includes outer scope |
| `__set_name__` exception | wrapped in `RuntimeError` | propagates directly |
| Invalid escape `"\d"` | `DeprecationWarning` | `SyntaxWarning` |

## Added in 3.13 (unavailable on 3.11, 3.12)

### Typing additions
| Feature | pre-3.13 alternative |
|---------|----------------------|
| `typing.TypeIs` (PEP 742) | `typing_extensions.TypeIs` |
| `typing.ReadOnly` (PEP 705) | `typing_extensions.ReadOnly` |
| PEP 696 TypeVar defaults (`TypeVar('T', default=int)`) | `typing_extensions.TypeVar` with `default=` |
| `copy.replace()` | construct a new instance manually (e.g. `dataclasses.replace()` for dataclasses, or re-instantiate manually for other types) |

## Added in 3.14 (unavailable on 3.11, 3.12, 3.13)

### New syntax
| Feature | pre-3.14 alternative |
|---------|----------------------|
| `t"..."` template strings (PEP 750) — `t` prefix returns `string.templatelib.Template` preserving static parts and interpolations separately | No backport; use f-strings or explicit string building |
| `except A, B:` (unparenthesized, no `as` clause) (PEP 758) | `except (A, B):` |
| `SyntaxWarning` for `return`/`break`/`continue` leaving a `finally` block (PEP 765) | Code that does this already silently misbehaves on all versions; warning is new in 3.14 |

### New modules
| Module | Purpose | pre-3.14 alternative |
|--------|---------|----------------------|
| `annotationlib` | Introspect deferred annotations (PEP 749); `Format.VALUE`, `Format.FORWARDREF`, `Format.STRING` | `typing.get_type_hints()` |
| `compression` | Package re-exporting `lzma`, `bz2`, `gzip`, `zlib` under canonical names (old names not deprecated) | Import from original module names |
| `compression.zstd` | Zstandard compression/decompression (PEP 784) | `zstandard` PyPI package |
| `concurrent.interpreters` | Multiple Python interpreters in same process for true multi-core parallelism (PEP 734) | `multiprocessing` for parallelism |
| `string.templatelib` | Runtime types for t-string objects (`Template`, `Interpolation`) | No equivalent |

### Removed APIs
| Removed | Deprecated since | Alternative |
|---------|-----------------|-------------|
| `ast.Bytes`, `ast.Ellipsis`, `ast.NameConstant`, `ast.Num`, `ast.Str` | 3.8 (warnings since 3.12) | `ast.Constant`; replace `visit_Num` etc. with `visit_Constant` |
| `ast.Constant.n`, `ast.Constant.s` | 3.12 | `ast.Constant.value` |
| `asyncio` child watcher API (`AbstractChildWatcher`, `FastChildWatcher`, `PidfdChildWatcher`, `SafeChildWatcher`, `ThreadedChildWatcher`, `get_child_watcher()`, `set_child_watcher()`) | 3.12 | Child watcher concept removed; no direct replacement |
| `pkgutil.get_loader()`, `pkgutil.find_loader()` | 3.12 | `importlib.util.find_spec()` |
| `urllib.request.URLopener`, `urllib.request.FancyURLopener` | 3.3 | `urllib.request.urlopen` |
| `sqlite3.version` | 3.12 | no replacement needed (was the pysqlite package version, not the SQLite library version) |
| `pty.master_open` | not warned before removal | `pty.openpty` returns `(master_fd, slave_fd)`, not a slave path; use `os.ttyname(slave_fd)` to get the path and close `slave_fd` if only the path is needed |
| `importlib.abc.ResourceReader` | 3.12 | `importlib.resources.abc.TraversableResources` |

### Behavioral changes
| Behavior | Before 3.14 | In 3.14 | Safe fallback |
|----------|------------|---------|---------------|
| Annotations evaluation | Eager at definition time (unless `from __future__ import annotations`) | Deferred by default — stored in annotate functions, evaluated only on demand | Use `typing.get_type_hints()` for runtime access on all versions |
| `asyncio.get_event_loop()` with no current loop | Implicitly created a new loop | Raises `RuntimeError` | Use `asyncio.run()` instead |
| `multiprocessing` default start method on Linux/non-macOS Unix | `'fork'` | `'forkserver'` | Explicitly call `multiprocessing.set_start_method('fork')` or `get_context('fork')` |
| `ProcessPoolExecutor` default start method (Linux/non-macOS Unix) | `'fork'` | `'forkserver'` | Pass `mp_context=multiprocessing.get_context('fork')` |
| `functools.partial` in class body | Not a method descriptor | Now a method descriptor — behaves like a bound method | Wrap with `staticmethod()` to preserve old behavior |
| `typing.Union` / `types.UnionType` identity | Two separate types; cached, `Union[int,str] is Union[int,str]` was `True` | `types.UnionType` is alias for `typing.Union`; unions no longer cached | Use `==` not `is` for union comparison on all versions |
| `repr(Union[int, str])` | `"typing.Union[int, str]"` | `"int \| str"` | Don't rely on repr for type comparison |

### Typing additions
| Feature | pre-3.14 alternative |
|---------|----------------------|
| `annotationlib` with `Format.VALUE`, `Format.FORWARDREF`, `Format.STRING` for controlled annotation evaluation | `typing.get_type_hints()` |

## Removed in 3.13 (work on 3.11/3.12; most emit warnings there)

PEP 594 "dead battery" modules: `aifc`, `audioop`, `cgi`, `cgitb`, `chunk`, `crypt`, `imghdr`, `mailcap`, `msilib`, `nis`, `nntplib`, `ossaudiodev`, `pipes`, `sndhdr`, `spwd`, `sunau`, `telnetlib`, `uu`, `xdrlib`.

Also removed in 3.13: `lib2to3` / `2to3` (deprecated 3.11) — manual migration.

### Additional removals in 3.13
| Removed | Alternative |
|---------|------------|
| `tkinter.tix` | no replacement; use `tkinter.ttk` |
| `unittest.makeSuite` | `unittest.TestLoader().loadTestsFromTestCase()` |
| `unittest.findTestCases` | `unittest.TestLoader().loadTestsFromModule()` |
| `unittest.getTestCaseNames` | `unittest.TestLoader().getTestCaseNames()` |
| `configparser.LegacyInterpolation` | `configparser.BasicInterpolation` or `ExtendedInterpolation` |
| `locale.resetlocale` | `locale.setlocale(category, '')` with the same category (`resetlocale()` defaulted to `locale.LC_ALL`) |
| `re.template` | no replacement; use `re.compile` |
| `typing.io` | import the names directly from `typing` (e.g. `typing.IO`) |

## Added in 3.15 (unavailable on 3.11, 3.12, 3.13, 3.14)

### New modules
| Module | Purpose | pre-3.15 alternative |
|--------|---------|----------------------|
| `profiling` | Statistical/sampling profiler | `cProfile`/`profile` |

### New builtins
| Feature | pre-3.15 alternative |
|---------|----------------------|
| `frozendict` (immutable dict) | `types.MappingProxyType(dict(mapping))` for a read-only snapshot (a proxy over the original dict shows its later changes); nothing hashable replaces it |
| `sentinel` (unique placeholder objects) | `object()` as a sentinel |

### Typing additions
| Feature | pre-3.15 alternative |
|---------|----------------------|
| `typing.TypeForm` | `typing_extensions.TypeForm` |

### New syntax
| Feature | pre-3.15 alternative |
|---------|----------------------|
| lazy import (`lazy import os`) | a regular `import os` at point of use (no true lazy-import backport) |
| unpacking in comprehensions (`[*x for x in xs]`) | `[y for x in xs for y in x]` or `itertools.chain.from_iterable` |

### Removed APIs
| Removed | Alternative |
|---------|------------|
| `typing.no_type_check_decorator` | no replacement (manual type-check suppression) |
| `ctypes.SetPointerType` | deprecated since 3.13; declare the class first, then assign `_fields_` with `POINTER(cls)` (the documented pattern for incomplete types) |
| `sre_compile`, `sre_constants`, `sre_parse` (modules, deprecated since 3.11) | no public replacement; they were internals of `re` |
| `http.server.CGIHTTPRequestHandler` | no replacement; use a proper WSGI app or static file server |
| `platform.java_ver` | no replacement (Jython-specific, not applicable to CPython) |
