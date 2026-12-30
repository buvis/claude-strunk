# Design: Probe every compat-table row (00015)

PRD: `docs/dev/project-management/prds/done/00015-probe-compat-table-rows-v1.md`. Baseline revision: `7988ee7` (gate, table and tests are byte-identical to `9feb4a8`).

## Architecture fit

The work lands in the release gate only. `dev/bin/verify-compat` runs `dev/bin/verify_compat_probes.py --check-table-only` once on the 3.11 floor, then the probe matrix on uv-managed CPython 3.11 to 3.15 with `typing_extensions==4.16.0`. `dev/bin/release-checks` and CI (`.github/workflows/lint.yml`, ubuntu-latest) both call `dev/bin/verify-compat`. The table under check is `skills/check-python-compat/references/compat-table.md`; it is read, never edited (scope: no `skills/` change).

Today the table check (`validate_against_compat_table`) works from the probe side: each assertion's backticked subject must appear, and every `##` section that holds it must carry the probe's boundary. Nothing works from the table side, so a row with no probe can vanish silently. This PRD adds the table side: every row and every PEP 594 module is an item with a stable key, and each item must be claimed by exactly one of a probe (`rows`) or an exemption (`EXEMPT_ITEMS`). Both directions fail: an unclaimed item, and a claim whose item is gone.

PRD 00032 consumes the item key, `EXEMPT_ITEMS` and `--list-items`. It adds a separate `ALTERNATIVES` manifest for the Alternative column; nothing here touches that column.

## Module placement

Edits to existing files:

- `dev/bin/verify_compat_probes.py`: keep the partial `parse_table_items` and `--list-items` already in the work tree; split the partial `validate_row_coverage` into `validate_row_coverage` and `validate_exemptions`; add the first-cell subject rule; extend `validate_against_compat_table` to accept a plain-text subject; add `rows` to every assertion; add new probe helpers and 42 new assertions; add `EXEMPT_ITEMS`; wire the two new checks into the main block.
- `dev/tests/verify-compat-table-crosscheck.test.sh`: keep the partial case 7 (`--list-items`); add the PRD's new cases.
- `docs/invariants.md`: row 1 only (probe count and gap text).
- `docs/dev/project-management/audit-results/compat-row-coverage-baseline.md`: rewrite with the correct recount (the partial file counted PEP 594 subjects as row matches: 40/43 and 0/19 are wrong; 37/46 and 3/16 are right) and add `## Exemption evidence`.
- `docs/dev/project-management/plans/next-feature-compat-coverage.md`: name the `facts checked` stamp file in the existing step 2 detail (no tick, no new step).

New file:

- `dev/tests/sweep-compat-table.test.sh`: one-time acceptance sweep, executable, not called by `release-checks` or CI.

`dev/tests/verify-compat-probes.test.sh` is edited only if its boundary case breaks. Premise recorded: `rg -c "boundary" dev/tests/verify-compat-probes.test.sh` prints 9 at `7988ee7`.

## Interfaces & contracts

Item key. `Item = tuple[str, str]` = `(section, label)`.

- `section` for a table row: `f"{h2} / {h3}"`, where `h2` is the `## ` heading text up to its first ` (` and `h3` is the full `### ` heading text. Example: `"Added in 3.12 / Removed modules (existed in 3.11, gone in 3.12)"`.
- `label` for a table row: the first cell, stripped. Cells split on `|` not preceded by a backslash (`re.split(r"(?<!\\)\|", line.strip().strip("|"))`).
- A data row is a line starting with `|` after a header line and its separator line (`^\|\s*[-:]+`), up to the first line that does not start with `|`. A `## ` or `### ` heading also ends a table.
- PEP 594 items: section is the literal `"Removed in 3.13 / PEP 594"`, one label per backticked token (without backticks) on every line matching `^PEP 594 "dead battery" modules: (.*)$` (`re.finditer` with `re.M`, not `re.search`). A second such line therefore repeats keys and fails as `duplicate item`. The `Also removed in 3.13: lib2to3 ...` line is not an item.
- Items are returned as the rows in table order, then the PEP 594 modules in line order. The real table at `7988ee7` yields 83 rows plus 19 modules = 102, all distinct.
- An item key may occur once. A repeated `(section, label)` (for example a row copied within its own `###` table, or a module named twice on the PEP 594 line) is an error, so a copy can never keep a deleted row's key alive.

Functions and data in `dev/bin/verify_compat_probes.py` (exact names):

```python
def parse_table_items(table_text: str) -> list[tuple[str, str]]
def validate_row_coverage(assertions: list[dict], exempt: dict[tuple[str, str], str], table_path: Path) -> list[str]
def validate_exemptions(exempt: dict[tuple[str, str], str], items: list[tuple[str, str]]) -> list[str]
EXEMPT_ITEMS: dict[tuple[str, str], str]
```

Every `ASSERTIONS` entry gains a required key `"rows": tuple[tuple[str, str], ...]` (may be empty). Four entries have `rows=()` because their subject is not in any first cell: `calendar-month-constants`, `typing-extensions-typeis-backport`, `typing-extensions-readonly-backport` (Alternative-column subjects, PRD 00032), and `removed-lib2to3` (prose line, not an item). The `new-module-annotationlib` entry lists both `annotationlib` rows.

Probed rule. An item `(s, l)` is probed by entry `e` when `(s, l) in e["rows"]` and either `` f"`{e['subject']}`" `` is a substring of `l`, or `e["subject"] == l` (plain-text label, and every PEP 594 label).

`validate_row_coverage` error lines (each returned without the prefix; the main block adds `TABLE MISMATCH: `). Format: `row[<section>|<label>]: <reason>`. Reasons, verbatim:

- `probe <id> names no table item` - a `rows` entry not among the table items.
- `probe <id> subject <subject> is not in the first cell` - the probed rule fails for an existing item.
- `exemption is stale; item is probed` - an item both probed (rule satisfied) and in `exempt`.
- `item has no probe or exemption` - a table item neither probed nor exempt.
- An entry with no `rows` key yields `probe <id> has no rows list` (format `probe <id> has no rows list`, no `row[...]` prefix).
- `duplicate item` - a key that `parse_table_items` returns more than once. It prints once per repeated key, and the key still counts as one item for the other rules.

`validate_exemptions` error lines, format `row[<section>|<label>]: <reason>`:

- `exemption is stale; names no table item` - key not among `items`.
- `exemption reason must be one nonblank line` - value not a `str`, or `value.strip() == ""`, or `"\n"` or `"\r"` in value.

Both return lines sorted by `(section, label)` then reason, so output is stable.

`validate_against_compat_table` change: an entry matches a table line when `` f"`{subject}`" `` is in the line, or the line starts with `|` and its first cell, split and stripped exactly as in `parse_table_items`, equals `subject`. Cell padding therefore never changes the result. Nothing else changes (backport ids still skip the boundary comparison).

Main block order: `--list-items` exits first (unchanged partial). Then `table_errors = validate_against_compat_table(ASSERTIONS, args.table) + validate_row_coverage(ASSERTIONS, EXEMPT_ITEMS, args.table) + validate_exemptions(EXEMPT_ITEMS, parse_table_items(args.table.read_text()))`, each printed as `TABLE MISMATCH: <line>`, then the existing `--check-table-only` exit. CLI flags stay `--check-table-only`, `--list-items`, `--table PATH`; `--list-items` prints `section<TAB>label` per line and exits 0.

New probe helpers (same `probe(side)` contract, raise `AssertionError("expected ..., got ...")` so the FAIL-line shape test stays green):

```python
def _warns_probe(call, label, until=None)
```
Calls `call()` under `warnings.catch_warnings(record=True)` with `simplefilter("always")`. Expects a `DeprecationWarning` (or subclass) when `side == "after"` and (`until is None` or `sys.version_info[:2] < until`); expects none otherwise. Messages: `expected a DeprecationWarning from <label>, got none` / `expected no DeprecationWarning from <label>, got one`.

```python
def _syntax_warning_probe(src, label)
```
Compiles `src` under `warnings.catch_warnings(record=True)` with `simplefilter("always")` set inside the block (the main loop's `simplefilter("ignore")` would otherwise hide the warning). Must compile on both sides. Expects a `SyntaxWarning` on `"after"`, none on `"before"`.

New assertions (id, boundary, subject, probe; each lists exactly its own row in `rows`):

| id | boundary | subject | probe |
|---|---|---|---|
| `pep695-generic-class-syntax` | 3.12 | `class Foo[T]:` | compile `class Foo[T]:\n    pass\n` |
| `fstring-backslash-syntax` | 3.12 | `f"{'\n'.join(x)}"` (literal backslash-n) | compile the same |
| `fstring-nesting-syntax` | 3.12 | `f"{f"{x}"}"` | compile the same |
| `fstring-multiline-comment-syntax` | 3.12 | `f-string comments in multiline` (plain label) | compile `f"""{x # c\n}"""\n` |
| `removed-module-asyncore` | 3.12 | `asyncore` | importable, removed |
| `removed-module-smtpd` | 3.12 | `smtpd` | importable, removed |
| `removed-api-ssl-match-hostname` | 3.12 | `ssl.match_hostname` | hasattr `ssl`, removed |
| `removed-api-locale-format` | 3.12 | `locale.format` | hasattr `locale`, removed |
| `removed-api-pkgutil-impimporter` | 3.12 | `pkgutil.ImpImporter` | hasattr `pkgutil`, removed |
| `deprecated-datetime-utcnow` | 3.12 | `datetime.utcnow()` | warns: `datetime.datetime.utcnow()` |
| `deprecated-datetime-utcfromtimestamp` | 3.12 | `datetime.utcfromtimestamp(ts)` | warns: `datetime.datetime.utcfromtimestamp(0)` |
| `deprecated-typing-bytestring` | 3.12 | `typing.ByteString` | warns: `isinstance(b"", typing.ByteString)` |
| `deprecated-calendar-january` | 3.12 | `calendar.January/February` | warns: `calendar.January` |
| `deprecated-bool-invert` | 3.12 | `~True` | warns: `operator.invert(True)` |
| `deprecated-gen-throw-3arg` | 3.12 | `gen.throw(typ, val, tb)` | warns: 3-arg throw into a started generator |
| `deprecated-tarfile-extract-no-filter` | 3.12 | `tarfile.extract()` | warns, `until=(3, 14)`: in-memory tar, one regular member `a`, extracted into a `tempfile.TemporaryDirectory` |
| `tstring-syntax` | 3.14 | `t"..."` | compile `t"..."\n` |
| `pep765-finally-syntax-warning` | 3.14 | `finally` | `_syntax_warning_probe` on a `return` inside `finally` |
| `new-module-compression-zstd` | 3.14 | `compression.zstd` | importable, added |
| `new-module-concurrent-interpreters` | 3.14 | `concurrent.interpreters` | importable, added |
| `removed-ast-constant-n` | 3.14 | `ast.Constant.n` | hasattr `ast:Constant` `n`, removed |
| `removed-asyncio-child-watcher` | 3.14 | `AbstractChildWatcher` | hasattr `asyncio`, removed |
| `removed-pkgutil-get-loader` | 3.14 | `pkgutil.get_loader()` | hasattr `pkgutil` `get_loader`, removed |
| `removed-configparser-legacyinterpolation` | 3.13 | `configparser.LegacyInterpolation` | hasattr, removed |
| `removed-locale-resetlocale` | 3.13 | `locale.resetlocale` | hasattr, removed |
| `removed-re-template` | 3.13 | `re.template` | hasattr, removed |
| `lazy-import-syntax` | 3.15 | `lazy import os` | compile `lazy import os\n` |
| `comprehension-unpacking-syntax` | 3.15 | `[*x for x in xs]` | compile the same |
| `removed-http-server-cgihttprequesthandler` | 3.15 | `http.server.CGIHTTPRequestHandler` | hasattr `http.server`, removed |
| `removed-platform-java-ver` | 3.15 | `platform.java_ver` | hasattr `platform`, removed |
| `removed-pep594-<name>` x12 | 3.13 | `<name>` | importable, removed: `audioop`, `cgi`, `cgitb`, `chunk`, `imghdr`, `mailcap`, `nntplib`, `pipes`, `sndhdr`, `sunau`, `uu`, `xdrlib` |

Totals: 43 existing + 42 new = 85 assertions.

`EXEMPT_ITEMS` (20 keys; each value one line, carrying the checked fact and date):

- The 12 Behavioral rows (5 under `Added in 3.12 / Behavioral differences`, 7 under `Added in 3.14 / Behavioral changes`): reason states behavior is out of scope for name, import, compile and warning probes (PRD 00015).
- `typing.Hashable`, `typing.Sized`: documentation-only deprecation; no `DeprecationWarning` on attribute access or `isinstance` on uv CPython 3.12.16 to 3.15.2 (2026-12-30).
- `sys.last_type/value/traceback`: documentation-only; `sys` has no module `__getattr__`, and reading `sys.last_type` after an error in `python -i -I` raises no warning under `simplefilter("error")` on 3.12.16 and 3.15.2 (2026-12-30).
- `shutil.rmtree(onerror=...)`: documentation-only; no `DeprecationWarning` when `onerror` is passed or called, and `shutil.rmtree` source has no `warn` call, on 3.12.16 to 3.15.2 (2026-12-30).
- `msilib`, `nis`, `ossaudiodev`, `spwd`: build-dependent module, absent on uv CPython 3.11.18 and 3.12.16 for macOS (2026-12-30), so local absence cannot prove the 3.13 removal.

## Data flow

1. `verify-compat` calls `verify_compat_probes.py --check-table-only` (3.11 floor).
2. The script reads the table once per check: `validate_against_compat_table` (probe side, boundary), `validate_row_coverage` (table side, both directions, first-cell rule, stale exemption), `validate_exemptions` (reason shape, missing item). All error lines print as `TABLE MISMATCH: ...`; any line means exit 1.
3. `verify-compat` then runs the matrix: each assertion picks `before` or `after` from its boundary and runs its probe; a failing probe prints `FAIL <id> (pyX.Y): expected ..., got ...`.
4. `--list-items` is a read-only side path for tests and PRD 00032.

## Reuse inventory

- `_compile_probe(src, label)` (`dev/bin/verify_compat_probes.py`): all new syntax rows.
- `_hasattr_probe(dotted_path, attr, added)` and `_resolve`: removed APIs, including `ast:Constant` for `ast.Constant.n`.
- `_importable_probe(module_name, added)`: removed and new modules, PEP 594 modules.
- `_probe_typevar_pep696_default`: the pattern for a custom probe with a side check.
- `_parse_compat_table_boundaries` and `_SECTION_RE`: unchanged; still the boundary source.
- `parse_table_items`, `--list-items` and crosscheck case 7: already in the work tree (partial edits), kept.
- `assert_mismatch` and `fail_test` in `dev/tests/verify-compat-table-crosscheck.test.sh`: new cases use them. The scratch-copy plus Python text-substitution pattern from case 6 of `dev/tests/verify-compat-probes.test.sh` is reused to inject a test exemption into a probes copy.
- No `_warns_probe` or `_syntax_warning_probe` exists: `rg -n "catch_warnings|record=True|SyntaxWarning" dev` finds only the main-loop `catch_warnings` with `simplefilter("ignore")` (control: the same `rg` finds that line, so the search works).

## Alternatives considered

1. Smallest diff: one generic per-item assertion generated from the first cell (for example, a hasattr derived from the backticked name). Rejected: many first cells are not importable names (`~True`, `gen.throw(typ, val, tb)`, f-string forms), and a generated probe could not check both sides of the boundary for syntax or warnings. It would also hide wrong claims behind a generator.
2. Key by the first backticked token. Rejected: it merges the two `annotationlib` rows (the defect the PRD names) and has no key for the three plain-text rows.
3. Chosen: `(section, label)` key, explicit `rows` on each hand-written assertion, explicit `EXEMPT_ITEMS`. The extra size (about 42 assertions and 20 exemptions) buys a deletion check for every item and a boundary check for 42 more claims. Exemptions are explicit, so a later probe makes the exemption stale and the gate says so.

Within the chosen design, `validate_exemptions` reports the missing-item stale case and `validate_row_coverage` reports the probed-and-exempt stale case. The PRD lists stale under both exports; this split keeps `validate_exemptions(exempt, items)` free of assertion data, as its signature requires.

## Risks & edge cases

- CI runs on Ubuntu. `compression.zstd`, `concurrent.interpreters` and the asyncio child watchers are present on uv CPython for Linux as far as known, but this session can only run macOS builds. If CI shows a platform gap, the fix is an exemption with evidence, not a weaker probe. The four PEP 594 build-dependent modules are exempt for that reason already.
- The tarfile probe expects no warning on 3.14 and later, where `data` became the default filter. The probe writes only inside a temporary directory, never an absolute path.
- A probe of a deprecated call must not leak warnings to stderr: each warning probe records warnings in its own `catch_warnings` block, inside the main loop's `simplefilter("ignore")`. `verify-compat-probes.test.sh` case 7 checks a green 3.12 run prints no `DeprecationWarning`.
- A subject that also appears under another `##` section fails the existing boundary check. Chosen subjects avoid shared tokens: `AbstractChildWatcher` (not `asyncio`), `finally` (not `SyntaxWarning`, which the 3.12 Behavioral table also names).
- A row edited in place (first cell reworded) changes its key: both the old `rows` entry and the new item fail. That is intended; the fix is to update `rows` in the same commit.
- Runtime: about 42 more probes per interpreter. Compare `time dev/bin/verify-compat` with the baseline (0.786 s measured in this session; 0.843 s recorded by the supervisor).
- Likely next changes: PRD 00032 adds `ALTERNATIVES`, keyed by the same item key and reading `EXEMPT_ITEMS`; a raised floor (October 2027) moves `versions` and may turn 3.11-only `before` sides into dead branches; a table edit for 3.16 adds rows that must arrive with probes. None is boxed in: the key and the two validators do not depend on the version list.

## Test strategy outline

- Unit-level through the CLI on table copies (`--check-table-only --table <copy>`), in `dev/tests/verify-compat-table-crosscheck.test.sh`. New cases, each naming its claim:
  1. A deleted formerly unprobed row (`locale.format`, whose name is a prefix of `locale.format_string`) fails with `row[Added in 3.12 / Removed APIs (individual symbols, not whole modules)|`locale.format`]`.
  2. The `New modules` `annotationlib` row deleted alone fails naming that row.
  3. The `Typing additions` `annotationlib` row deleted alone fails naming that row.
  4. An added row with no probe and no exemption fails with `item has no probe or exemption`.
  5. A stale exemption (a probed row also exempt, injected into a probes copy) fails with `exemption is stale; item is probed`.
  6. A blank reason fails with `exemption reason must be one nonblank line`.
  7. A two-line reason fails with the same reason.
  8. A module deleted from the PEP 594 line (`audioop`) fails naming `row[Removed in 3.13 / PEP 594|audioop]`.
  9. A row moved to another `###` section of the same `##` (`asyncore` from Removed modules to Removed APIs) fails naming both keys.
  10. A probed row copied within its own `###` table (the `New modules` `annotationlib` row duplicated) fails with `duplicate item` naming that key.
  11. A second copy of the PEP 594 module line fails with `duplicate item` naming `row[Removed in 3.13 / PEP 594|aifc]`.
  12. The plain `f-string comments in multiline` row rewritten with no cell padding (`|f-string comments in multiline|...`) passes `--check-table-only` (exit 0).
- Cases 1 to 4 and 8 to 11 are bug cases. Cases 5 to 7 (exemption shape) and 12 (padding) guard new behavior and need no fail-first run against the old gate. Case 12 binds only if a padding-sensitive matcher fails it: during the build, run case 12 once against a copy of the finished gate whose plain-subject match is reverted to `line.startswith(f"| {subject} |")` and record that it fails.
- Each new bug case must fail against the old gate: run the updated test script against a scratch tree exported from `7988ee7` and record which cases fail.
- Matrix: `uv run --python 3.11 --no-project dev/bin/verify_compat_probes.py` and the 3.15 run with `--with typing_extensions==4.16.0` print no `FAIL`; then `dev/bin/verify-compat`, `dev/tests/verify-compat-probes.test.sh` (same falsifying cases, never fewer) and `dev/bin/release-checks`.
- Sweep: `dev/tests/sweep-compat-table.test.sh` deletes each of the 102 items once: one table line, or one module token on the PEP 594 line. For each copy it first requires `--list-items` of the copy to equal the original list with exactly that item removed (so no fixture deletes a second item, such as the other `annotationlib` row), then requires exit 1 and a `TABLE MISMATCH: row[<that item>]` line. It asserts it ran exactly as many cases as `--list-items` prints.
- ShellCheck the new and changed scripts.

## Review log

Dispatch 1 ran in Kiro CLI 2.x headless, model `claude-opus-5.5`, effort high, read-only tools (native Claude is held until 2027-01-03). No cardinal sin or blocker.

- non-blocker: the Behavioral exemption reason claims no probe can reach the rows; `Invalid escape "\d"` is a compile-warning claim a probe can reach, and a few others have one-line runtime probes. Reason text must state only the PRD scope decision.
- non-blocker: the `still works but warns` heading is false for `typing.Hashable`, `typing.Sized`, `sys.last_type/value/traceback` and `shutil.rmtree(onerror=...)`, and the tarfile row does not say 3.14 made `data` the default. A skills fix needs an attended release; record the evidence and a follow-up.
- non-blocker: the fail-first run against `7988ee7` aborts at the injection cases under `set -euo pipefail`; table-only bug cases must run first, `assert_mismatch` needs an optional probes path, and fail-first evidence is the old gate's exit 0.
- non-blocker: the sweep deletion method is unspecified; a substring delete of `` `annotationlib` `` removes both rows. Delete exactly one line and assert the item list lost exactly that item.
- non-blocker: the Linux behavior of the new probes is only known after CI; make a green CI run on the branch a merge precondition.
- non-blocker: a multi-name row counts as probed after one name; say so in the evidence record and do not claim every name is probed.
- question: duplicate item keys collapse in a set.
- question: whether a rows entry with a failed subject rule also yields `item has no probe or exemption`, and where key-less lines sort.
- question: "items in table order" is false for PEP 594 items, which come after all rows.
dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 6, question 3

Dispatch 2 ran `codex-run.sh` (codex CLI, model `gpt-6.2-sol`, provider openai, read-only sandbox). The nested sandbox refused its file reads (exit 71), so it reviewed the doc text alone.

- blocker (fixed): duplicate item keys let a copied row keep a deleted row's key alive. `## Interfaces & contracts` now makes a repeated key a `duplicate item` error, and `## Test strategy outline` adds case 10.
- non-blocker: the substring test `` `subject` `` can match across a closing and an opening backtick (subject ` and ` in `` `foo` and `bar` ``); compare against parsed first-cell code spans instead.
- non-blocker: the plain-label boundary match `| <subject> |` depends on cell padding while the item key is stripped; match against the parsed, stripped first cell.
dispatch 2 (codex): cardinal-sin 0, blocker 1, non-blocker 2, question 0

Dispatch 3 ran `codex-run.sh` (codex CLI, model `gpt-6.2-sol`), with the relevant code and table lines pasted into the prompt.

- blocker (fixed): a second PEP 594 module line was ignored by `re.search`. `parse_table_items` now reads every such line, so a repeat fails as `duplicate item`; test case 11.
- blocker (fixed): the plain-label boundary match depended on cell padding (dispatch 2 non-blocker, raised to blocker). It now compares the parsed, stripped first cell; test case 12.
dispatch 3 (codex): cardinal-sin 0, blocker 2, non-blocker 0, question 0

Dispatch 3 was under-engaged (2 findings), so it ran once more with named sections (codex CLI, model `gpt-6.2-sol`). It confirmed the three earlier blocker fixes closed in the design text.

- blocker (fixed): `_syntax_warning_probe` recorded warnings without resetting the filter, so the main loop's `ignore` would hide the 3.14 `SyntaxWarning`. The contract now sets `simplefilter("always")` inside the block.
- blocker (fixed): case 12 cannot fail against `7988ee7`, which has no assertion for that label. Case 12 is now a new-behavior case, bound by one recorded run against a padding-sensitive matcher copy.
- non-blocker (adopted into the sweep contract, since dispatch 1 raised it too): each sweep fixture must remove exactly its own item.
dispatch 3 (codex): cardinal-sin 0, blocker 2, non-blocker 1, question 0

The dispatch-3 fixes are text fixes made after the last dispatch; no reviewer has checked them. The 3-dispatch ceiling is reached. Open cardinal sins and blockers: none.
