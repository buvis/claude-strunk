# Design: probe the Python rulings outside the compat table

## Architecture fit

The work lands in the gate layer (`dev/tests/`). `dev/bin/release-checks` already runs `dev/tests/rulings.test.sh`, and `.github/workflows/lint.yml` runs `release-checks` on every push to master and every PR, so the probes run in CI too. They must hold on any interpreter `uv` picks and on Linux. No new gate entry. The product (`skills/`) changes only where a probe shows a false fact; such a commit is subject to AGENTS.md invariant 7 (master is live).

## Module placement

- Edit `dev/tests/rulings.test.sh`: probe helper, one `probe` line per probe id, header comment. The web text checks (PRD 00017) and the two skill-text checks for `PytestUnknownMarkWarning` and the absent `silently not collected` stay.
- New `dev/tests/ruling_probes.py`: all Python probe bodies.
- Edit `docs/invariants.md`: update the line that names PRD 00021 as an open gap, to what this PRD closes and what stays open.
- `CHANGELOG.md` and skill files: only for a false fact.

## Interfaces & contracts

### Bash side

`dev/tests/rulings.test.sh` (no arguments, exit 0 = all pass):

```bash
# probe <probe-id> <skill-file> <exact phrase> [extra uv args...]
probe() {
  local id="$1" file="$2" phrase="$3" before=$fail rc=0
  shift 3
  probes=$((probes + 1))
  check "$id: ruling text changed: update the probe or the ruling" rg -F -q -- "$phrase" "$file"
  uv run --no-project --with pytest --with pytest-asyncio "$@" python "$repo_root/dev/tests/ruling_probes.py" "$id" || rc=$?
  case $rc in
    0) pass=$((pass + 1)) ;;
    10) fail_test "$id: the fact is false" ;;
    *) fail_test "$id: probe could not run (exit $rc)" ;;
  esac
  if [ "$fail" -eq "$before" ]; then echo "probe $id: ok"; else echo "probe $id: FAIL"; probe_failures=$((probe_failures + 1)); fi
}
```

Both parts always run. The script ends with `$probes probes, $probe_failures failures` then `rulings.test.sh: $pass passed, $fail failed`.

One extra check: the ids used in `probe` lines (collected in a bash string by `probe`) equal the sorted output of `ruling_probes.py --list`, so no Python probe is left unrun.

### Python side

`dev/tests/ruling_probes.py`:

- `python ruling_probes.py <probe-id>`: exit 0 = fact holds; exit 10 = fact false (`AssertionError` caught in `main`, message on stderr; 10 because `uv` and an uncaught Python error both exit 1); exit 2 = unknown id or any other exception (traceback on stderr). Every code other than 0 and 10 is reported as "probe could not run". `--list` prints the ids, one per line, sorted.
- Refuses to run optimized: `if sys.flags.optimize: sys.exit(2)` (asserts would be stripped).
- `PROBES: dict[str, Callable[[Path], None]]`, filled by the decorator `probe(probe_id: str)`. Each probe gets a fresh `tempfile.TemporaryDirectory()` path.
- `clean_env(extra: dict[str, str] | None = None) -> dict[str, str]`: `os.environ` without `PYTEST_ADDOPTS`, `PYTEST_PLUGINS`, `PYTEST_DISABLE_PLUGIN_AUTOLOAD`, `PYTHONOPTIMIZE`, plus `extra`. Every subprocess uses it.
- `run_pytest(tmp: Path, files: dict[str, str], *args: str, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]`: writes files, runs `[sys.executable, "-m", "pytest", "--no-header", "-p", "no:cacheprovider", *args]`, `cwd=tmp`, `env=clean_env(env)`, captured text.
- A probe that expects a failure asserts the specific error text, and has a passing control where a broken setup could produce the failure.

### Versions

No probe selects a version of any package or interpreter. The PRD forbids it: "with no version pins". Two sub-clauses describe OLD versions and are therefore recorded as historical, not probed: "older pytest skips it with a warning" (python-testing line 35) and "since 3.10" (python-patterns line 14). The rest of both lines is probed. The task report names both, and the final report raises them as a follow-up for the owner (add a `facts checked` date or cut the clause; either is a product change that needs a release). `docs/invariants.md` records the same.

### Probes for `skills/python-testing/SKILL.md`

**Guarded text rule (binds both probe tables; the `phrase` column only locates the clause).** The `rg -F` argument is the COMPLETE statement of the fact, copied verbatim from the skill file, with its subject, its polarity and every token the probe asserts: the whole bullet text after `- ` (python-testing), the whole table row (python-patterns lines 14-18), the whole comment or bullet line (other python-patterns lines; for a fact split over two comment lines, the `phrase` argument holds both, and `rg -F` with a newline in the pattern matches either, so `probe` then makes one `rg -F` check per line). Two probes of one line may pass the same full text. So `--strict-markers` to `--strict-marker`, `strict` to `auto`, "shared across calls" to "fresh on every call", or a changed union syntax all fail the text check. "Short" in the PRD yields to its success criterion "a change to a guarded sentence with no change to its probe fails the test".

**Whole lines (overrides the sketch and the wording above).** The text check is `rg -F -x -q`: each guarded line is the ENTIRE line of the skill file, including the `- ` bullet prefix, `# ` comment marker, table pipes and trailing text, so words appended to a ruling fail it. A fact that spans several lines must match them contiguously and in order (compare the block in `ruling_probes.py` or bash), not one `rg` per line.

Each phrase below locates the clause in the skill line.

| id | line | phrase | fact |
|----|------|--------|------|
| patch-where-used | 13 | `Patch where the name is *used*, not where it's defined` | import `service` BEFORE patching. With `from dep import fetch`, patching `dep.fetch` leaves `service` unpatched and patching `service.fetch` replaces it. The skill's example form: with `import dep` in `service`, `patch("service.dep")` replaces it, and `patch("dep")` raises `TypeError` |
| autospec | 14 | `` `autospec=True` so the mock rejects calls the real API would reject `` | autospec raises `TypeError` on a wrong signature; a plain `patch` accepts it |
| async-assert | 16 | `` assert with `assert_awaited_once()`, not `assert_called_once()` `` | an `AsyncMock` called and not awaited passes `assert_called_once` and fails `assert_awaited_once` |
| yield-teardown | 19 | `` `yield` for teardown `` | the line after `yield` runs, also when the test fails |
| tmp-path | 22 | `` `tmp_path` for temp files (auto-cleanup, `Path` API) `` | `tmp_path` is a `pathlib.Path`; over 5 pytest runs with `PYTEST_DEBUG_TEMPROOT` set to the probe dir, the first run's directory is gone |
| parametrize-ids | 25 | `` distinct test IDs, filterable with `-k` `` | each case has its own node id; `-k` selects exactly one |
| auto-ids | 26 | `pytest already auto-names plain str/int/bool readably` | str, int, bool params give ids from the value; object and tuple params give `name0`-style ids |
| ini-options | 29 | `` `[tool.pytest.ini_options]`), not a separate `pytest.ini` `` | a marker registered only under `[tool.pytest.ini_options]` in `pyproject.toml` passes `--strict-markers` |
| strict-markers | 30 | `` fails instead of passing with only a `PytestUnknownMarkWarning` `` | without the flag: exit 0 and the warning; with it: non-zero and the marker name |
| register-markers | 31 | `Register custom markers` | a registered marker passes, a typo of it fails under `--strict-markers` |
| cov-missing | 32 | `pytest --cov=src --cov-report=term-missing` | output has the `Missing` column with the uncovered line number (extra uv args `--with pytest-cov`) |
| async-strict | 35 | `` does not run. pytest 8.4+ fails it `` | an unmarked async test: non-zero exit, "collected 1 item", "1 failed", no "1 passed", "async def functions are not natively supported" |
| async-auto | 35 | `` Set `asyncio_mode = "auto"` in `[tool.pytest.ini_options]` `` | with that key in `pyproject.toml` the same test runs: "1 failed" and "assert False" |
| asyncio-fixture | 36 | `` Use `@pytest_asyncio.fixture` for async fixtures in strict mode `` | strict mode: `@pytest_asyncio.fixture` yields the value; `@pytest.fixture` on an async function errors |

Every assertion of the existing cases 1-3 is carried into async-strict, async-auto and strict-markers.

Disposition by line, `python-testing`: 8 taste; 13, 14 probed; 15 taste; 16, 19 probed; 20, 21 taste; 22, 25, 26, 29-32, 35, 36 probed (35: the "older pytest" clause historical).

### Probes for `skills/python-patterns/SKILL.md`

| id | line | phrase | fact |
|----|------|--------|------|
| union-runtime | 14 | `Runtime syntax since 3.10` | `int \| str` works in `isinstance`, and `typing.get_type_hints` (forces evaluation on 3.14+) of a function annotated `int \| str` returns it |
| protocol | 15 | `` `Protocol`, not `ABC`, for duck typing `` | a class with no inheritance passes `isinstance` against a `@runtime_checkable` `Protocol` |
| frozen-dataclass | 16 | `` `@dataclass(frozen=True)` for immutable records `` | assigning a field raises `FrozenInstanceError`; a `NamedTuple` field assignment raises `AttributeError` |
| raise-from | 17 | `` A bare `raise New()` still chains implicitly `` | inside `except`: `raise New() from e` sets `__cause__`; `raise New()` (a NEW exception, no `from`; not the argument-less `raise` statement) sets `__context__`, leaves `__cause__` `None`, and the traceback says "During handling"; `raise New() from None` sets `__suppress_context__` and the traceback drops the old exception |
| wraps | 18 | `` Without it the wrapper loses `__name__`, `__doc__`, signature `` | without `functools.wraps` name, doc and `inspect.signature` are the wrapper's; with it, the original's |
| kebab-module | 25 | `` `import my-script` is a `SyntaxError` `` | compiling it raises `SyntaxError` |
| mutable-default | 30 | `Mutable default argument` | the default list is shared between calls; the `None` form is not |
| except-scope | 35 | `Bare except — swallows SystemExit, KeyboardInterrupt` | bare `except:` catches both; `except Exception` catches neither |
| slots | 39 | `__slots__ kills __dict__ and dynamic attributes` | an unsubclassed `__slots__` class has no `__dict__` and rejects a new attribute |
| name-mangling | 42 | `__double_leading is name-mangled to _Class__double_leading` | `__x` is stored as `_Class__x`; a subclass `__x` does not overwrite it |
| generator-lazy | 56 | `Generators for lazy iteration` | a generator runs no body before the first `next` |
| environ | 60 | `` a missing secret must raise `KeyError` `` | with the key removed first, `os.environ[key]` raises `KeyError` and `.get` returns `None` |
| bandit | 62 | `bandit -r src/` | `bandit -r src/` reports an issue for a file in `src/` (extra uv args `--with bandit`) |

Disposition by clause, `python-patterns`: 8 taste; 14 probed ("since 3.10" historical); 15 probed; 16 frozen and NamedTuple probed, "plain dataclass only when you must mutate" and "Pydantic only when you need validation" taste; 17, 18 probed; 19 taste (no behavior claim); 23 taste; 25 SyntaxError probed, distribution-name to snake_case mapping taste; 30-33, 35-37, 39-40 probed (the examples' lines follow their comment); 42 probed; 43 "Surprises you in subclasses" probed with 42, "pickling, and monkey-patching" taste (a consequence of the rename); 45, 48 taste; 52 taste (tool choice and annotation policy); 56 context managers taste, generators probed; 60 probed; 61 taste; 62 probed. The task report holds one row per ruling line in this form.

### Quick reference (probe id `compat-quickref`)

`probe compat-quickref skills/check-python-compat/SKILL.md "## Quick reference"`. Pure text comparison in Python, repo root from `Path(__file__).resolve().parents[2]`. A table of five expected rows, each `(trap cell, direction, version, fix cell, table row first cell, table row alternative cell)`; `fix cell` and the two table cells are the FULL cell texts, copied verbatim from the two files today:

| trap | direction | version | compat-table row |
|---|---|---|---|
| `type X = ...` statement | Added | 3.12 | `type X = int` (PEP 695) |
| `f"{x:{"y"}}"` nested quotes | Added | 3.12 | f-string quote reuse |
| `distutils` | Removed | 3.12 | `distutils` |
| `except A, B:` (PEP 758) | Added | 3.14 | the `except A, B:` row under `## Added in 3.14` |
| `t"..."` template strings (PEP 750) | Added | 3.14 | the `t"..."` row |

Assertions, each failure message naming the row:

- The quick-reference rows' trap cells equal the five expected ones as a LIST (an added, removed or duplicated row fails).
- "Requires" cell equals `3.12+`, `3.14+` for Added rows and `removed 3.12` for the Removed row.
- "Fix for 3.11" cell equals the expected fix cell exactly.
- Exactly one compat-table line has the expected first cell, and its alternative cell (second column, third in the "Removed APIs" tables is not used by any of these rows) equals the expected one exactly.
- Version and direction: for Added rows the enclosing `## ` heading matches `^## Added in (\d+\.\d+)` with that version by equality; for `distutils` the enclosing `### ` heading is `### Removed modules (existed in 3.11, gone in 3.12)` under `## Added in 3.12`.

Cells are split on `|` that is not preceded by a backslash.

## Data flow

`release-checks` -> `rulings.test.sh` -> per probe: `rg -F` on the skill file, then `uv run` -> `ruling_probes.py <id>` -> temp files -> pytest or python subprocess -> exit 0/1/2 -> counters -> summary.

## Reuse inventory

- `dev/tests/rulings.test.sh`: `check`, `fail_test`, `contains`, `lacks`, `rg_absent` and the temp-dir trap stay if still used; `run_pytest` and cases 1-3 move into Python.
- `dev/bin/verify_compat_probes.py`: probes the compat table itself; not reused, the quick reference is a text comparison.
- Nothing else found: `rg -l "uv run" dev` shows only these gate files.

## Alternatives considered

1. Smallest diff: all probes as heredocs in the bash script. Far past 300 lines, which the PRD forbids.
2. One pytest file for all facts: pytest would test itself in one process, one broken config hides everything, and the PRD names a `ruling_probes.py` run by the script.
3. Chosen: bash keeps text checks and counting, one Python file with an id-dispatched probe per ruling. About 0.2 s per `uv run` warm.

## Risks & edge cases

- A cold `uv` cache downloads pytest, pytest-asyncio, pytest-cov and bandit; offline, the gate fails with "probe could not run". The 60 s limit is for a warm cache.
- A new release of a probed tool can turn the gate red. That is the intent.
- Line 25 "is not importable" is limited by its own parenthesis to the `import` statement (`importlib` can load such a file). Line 39 says to use `__slots__` only on classes you will not extend, so the subclass case is outside the ruling.
- Likely next changes: PRD 00023 adds shell probes (the run part is Python, which can run `bash`); PRD 00024 trims rulings, and each removed line removes its probe in the same commit (the text part and the `--list` check enforce it).

## Test strategy outline

- The script is the test. Fail-closed proof in a scratch copy: change a guarded phrase (see "ruling text changed"); invert the expected value of three probes and record the failure lines; change one quick-ref version (`compat-quickref` fails). Revert all.
- Scratch copy: change a fact while keeping its `phrase` column text (python-testing line 30 `--strict-markers` to `--strict-marker`; python-patterns line 30 "shared" to "fresh"); both fail.
- `dev/bin/release-checks` exits 0; runtime under 60 s warm (`time`).

## Review log

- non-blocker: the quick-reference table is a summary; copy the five trap, fix, first and alternative cells verbatim from the two skill files (the PEP 758 trap cell is longer than shown).
- non-blocker: pass `"$repo_root/skills/..."` to `probe`; initialise `probes` and `probe_failures` to 0; sort ids with `LC_ALL=C sort`.
- non-blocker: record the "8.4+" threshold as historical too.
- non-blocker: name PRD 00022 in docs/invariants.md as home for the facts-checked stamp of the two Python skills.
- non-blocker: python-patterns line 43 monkey-patching is a behavior (assert that setattr of `__x` from outside leaves `_Class__x`); give line 61 a reason other than "no behavior claim".
dispatch 1 (claude): cardinal-sin 0, blocker 2, non-blocker 5, question 0
- non-blocker: `isinstance` on a `@runtime_checkable` protocol checks member presence only; say so in the probe's assertion message (the ruling is a design choice, structural vs nominal).
- non-blocker: a `__slots__` class with an unslotted BASE keeps `__dict__`; python-patterns line 39 does not say this. The implementer runs it and, if the ruling is judged false, fixes it per the PRD (a skill change, so AGENTS.md invariant 7 applies) or records it as a follow-up.
dispatch 2 (codex): cardinal-sin 0, blocker 1, non-blocker 2, question 0
- dispatch 3 blocker: `rg -F` matches substrings, so text appended to a ruling passes. The fix ("Whole lines" paragraph) was applied AFTER dispatch 3 and is not reviewer-verified.
dispatch 3 (codex): cardinal-sin 0, blocker 1, non-blocker 0, question 0
