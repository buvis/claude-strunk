# Compat row coverage baseline

Measured on 2026-12-30 at `7988ee7`, the revision before the first edit of PRD 00015. Table: `skills/check-python-compat/references/compat-table.md`. Gate: `dev/bin/verify-compat` with `dev/bin/verify_compat_probes.py`.

`9feb4a8` and `7988ee7` have byte-identical gate, table and compat tests (`dev/bin/verify-compat`, `dev/bin/verify_compat_probes.py`, `dev/tests/verify-compat*`, `compat-table.md`). The PRD's numbers for `9feb4a8` reproduce at `7988ee7`.

A row or module is matched when an assertion of the gate names it as an exact subject. A missed deletion is an item whose deletion from a fresh table copy leaves the old gate green.

| Unit | Items | Matched | Unmatched | Missed deletions (old gate) |
|---|---:|---:|---:|---:|
| Markdown data rows | 83 | 37 | 46 | 47 |
| PEP 594 modules | 19 | 3 | 16 | 16 |

- Matched modules: `aifc`, `crypt`, `telnetlib`.
- The 47 missed row deletions are the 46 unmatched rows plus both `annotationlib` rows (`Added in 3.14 / New modules` and `Added in 3.14 / Typing additions`), minus the `calendar.January/February` row. The gate catches that row through `calendar.JANUARY`/`calendar.FEBRUARY`.
- An earlier partial count of this file treated PEP 594 subjects as row matches (40/43 rows, 0/19 modules, 63 missed). That count was wrong.

## Baseline runtime

- `time dev/bin/verify-compat`: 0.786 s in this session (43 assertions x 5 interpreters). The supervisor recorded 0.843 s.
- `rg -c boundary dev/tests/verify-compat-probes.test.sh` prints `9`.

## Unmatched items

The split follows the design doc `designs/00015-probe-compat-table-rows-v1-design.md`: its new-assertion table (30 rows, 12 modules) and its `EXEMPT_ITEMS` list (16 rows, 4 modules).

### Needs a probe (30 rows, 12 modules)

Added in 3.12 / New syntax:

- `class Foo[T]:` (PEP 695)
- f-string backslashes: `f"{'\n'.join(x)}"`
- f-string nesting: `f"{f"{x}"}"`
- f-string comments in multiline

Added in 3.12 / Removed modules (existed in 3.11, gone in 3.12):

- `asyncore`
- `smtpd`

Added in 3.12 / Removed APIs (individual symbols, not whole modules):

- `ssl.match_hostname`
- `locale.format`
- `pkgutil.ImpImporter`

Added in 3.12 / Deprecated in 3.12 (still works but warns):

- `datetime.utcnow()`
- `datetime.utcfromtimestamp(ts)`
- `typing.ByteString`
- `calendar.January/February` (deletion already caught by the old gate)
- `~True` (bitwise invert bool)
- `gen.throw(typ, val, tb)` 3-arg
- `tarfile.extract()` without filter

Added in 3.14 / New syntax:

- `t"..."` template strings (PEP 750)
- `SyntaxWarning` for `return`/`break`/`continue` leaving a `finally` block (PEP 765)

Added in 3.14 / New modules:

- `compression.zstd`
- `concurrent.interpreters`

Added in 3.14 / Removed APIs:

- `ast.Constant.n`, `ast.Constant.s`
- `asyncio` child watcher API
- `pkgutil.get_loader()`, `pkgutil.find_loader()`

Removed in 3.13 / Additional removals in 3.13:

- `configparser.LegacyInterpolation`
- `locale.resetlocale`
- `re.template`

Added in 3.15 / New syntax:

- lazy import (`lazy import os`)
- unpacking in comprehensions (`[*x for x in xs]`)

Added in 3.15 / Removed APIs:

- `http.server.CGIHTTPRequestHandler`
- `platform.java_ver`

PEP 594 modules: `audioop`, `cgi`, `cgitb`, `chunk`, `imghdr`, `mailcap`, `nntplib`, `pipes`, `sndhdr`, `sunau`, `uu`, `xdrlib`.

### Exempt (16 rows, 4 modules)

Excluded by the PRD's Behavioral scope decision (12 rows):

- Added in 3.12 / Behavioral differences: `isinstance()` with runtime protocols; Comprehension in traceback; `locals()` in comprehension; `__set_name__` exception; Invalid escape `"\d"`.
- Added in 3.14 / Behavioral changes: Annotations evaluation; `asyncio.get_event_loop()` with no current loop; `multiprocessing` default start method on Linux/non-macOS Unix; `ProcessPoolExecutor` default start method (Linux/non-macOS Unix); `functools.partial` in class body; `typing.Union` / `types.UnionType` identity; `repr(Union[int, str])`.

No probe can reach it (4 rows, 4 modules):

- Added in 3.12 / Deprecated in 3.12: `typing.Hashable`, `typing.Sized`, `sys.last_type/value/traceback`, `shutil.rmtree(onerror=...)`.
- PEP 594 modules: `msilib`, `nis`, `ossaudiodev`, `spwd`.

## Exemption evidence

Checked 2026-12-30 on the uv-managed CPython 3.11.18, 3.12.16, 3.13.18, 3.14.10 and 3.15.2 (`macos-aarch64`, `sys.platform == "darwin"`). Every command runs with `UV_PYTHON_PREFERENCE=only-managed`; `<v>` is each of the five versions.

Commands:

- C1: `uv run --python <v> --no-project python -I -W error -c 'import typing; isinstance(1, typing.Hashable); isinstance([], typing.Sized)'` exits 0 on all five: no warning.
- C2: `uv run --python <v> --no-project python -I -W error -c 'import shutil, inspect; shutil.rmtree("/nonexistent/x", onerror=lambda *a: None); print("warn" in inspect.getsource(shutil.rmtree))'` exits 0 and prints `False` on all five: the `onerror` callback runs and nothing warns.
- C3: `printf 'import warnings\nwarnings.simplefilter("error")\n1/0\nimport sys\nprint(sys.last_type.__name__, hasattr(sys, "__getattr__"))\n' | uv run --python <v> --no-project python -i -I -q` prints `ZeroDivisionError False` on all five. In a script, `hasattr(sys, "last_type")` is `False` on all five: the attribute exists only after an uncaught exception in interactive mode, and `sys` has no module `__getattr__` that could warn.
- C4: `uv run --python <v> --no-project python -I -c 'import importlib.util as u; print([m for m in ("msilib", "nis", "ossaudiodev", "spwd") if u.find_spec(m)])'` prints `[]` on all five, also on 3.11 and 3.12.

| Exempt item | Fact | Command | Checked |
|---|---|---|---|
| `typing.Hashable` | No warning on `isinstance` use in 3.11.18-3.15.2, so no warning exists for a probe to observe. | C1 | 2026-12-30 |
| `typing.Sized` | No warning on `isinstance` use in 3.11.18-3.15.2, so no warning exists for a probe to observe. | C1 | 2026-12-30 |
| `sys.last_type/value/traceback` | Set only in interactive mode after an uncaught exception; access warns on none of 3.11.18-3.15.2. | C3 | 2026-12-30 |
| `shutil.rmtree(onerror=...)` | No runtime warning in 3.11.18-3.15.2; the source of `shutil.rmtree` has no `warn`. | C2 | 2026-12-30 |
| PEP 594 `msilib` | Absent from all five darwin builds, so the host cannot show the 3.13 removal. | C4 | 2026-12-30 |
| PEP 594 `nis` | Absent from all five darwin builds, so the host cannot show the 3.13 removal. | C4 | 2026-12-30 |
| PEP 594 `ossaudiodev` | Absent from all five darwin builds, so the host cannot show the 3.13 removal. | C4 | 2026-12-30 |
| PEP 594 `spwd` | Absent from all five darwin builds, so the host cannot show the 3.13 removal. | C4 | 2026-12-30 |

The 12 rows below are exempt by the PRD's Behavioral scope decision, not by a fact. No command ran for them on 2026-12-30, and this record does not check their table text:

- Added in 3.12 / Behavioral differences: `isinstance()` with runtime protocols; Comprehension in traceback; `locals()` in comprehension; `__set_name__` exception; Invalid escape `"\d"`.
- Added in 3.14 / Behavioral changes: Annotations evaluation; `asyncio.get_event_loop()` with no current loop; `multiprocessing` default start method on Linux/non-macOS Unix; `ProcessPoolExecutor` default start method (Linux/non-macOS Unix); `functools.partial` in class body; `typing.Union` / `types.UnionType` identity; `repr(Union[int, str])`.

## Table defects found

Recorded for the gate only. This PRD edits nothing under `skills/`. The two table defects need an attended fix of `skills/check-python-compat/references/compat-table.md` with a release (invariant 7).

- The heading `Deprecated in 3.12 (still works but warns)` is false for `typing.Hashable`, `typing.Sized`, `sys.last_type/value/traceback` and `shutil.rmtree(onerror=...)`. C1, C2 and C3 show no warning on 3.11.18-3.15.2.
- The `tarfile.extract()` without filter row does not say that 3.14 made `data` the default filter. C5: extracting a member named `../up.txt` into a subdirectory of a temporary directory, with no `filter` argument, extracts it with a `DeprecationWarning` on 3.12.16 and 3.13.18, and raises `tarfile.OutsideDestinationError` with no warning on 3.14.10 and 3.15.2 (2026-12-30).
- The gate counts a row that names several symbols as probed after an assertion names one of them. The other names of the row stay unchecked.
