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
