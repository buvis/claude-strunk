# PRD 00021 Python ruling probes

On 2026-12-29 the scratch uv environment used Python 3.15.2, pytest 9.2.0, pytest-asyncio 1.5.0 and Ruff 0.17.8. Line numbers refer to the skills before edits. The corrections record independent scratch examples run before editing [the original rulings](https://github.com/buvis/claude-strunk/blob/9feb4a87d98323134ede7a935ce31281e78fb901/skills/python-patterns/SKILL.md#L23-L46). The two skill tables describe the permanent probes. Preferences on the same line remain policy.

## Corrections to python-patterns

- **23**. The claim “`my-script.py` is not importable” was too broad. Compiling `import my-script` raised `SyntaxError`, but `importlib.import_module("my-script")` loaded the file and exposed `answer = 42`. Keep the naming rule so ordinary imports work.
- **33, 34**. “`__slots__` kills `__dict__` and dynamic attributes” missed inherited and declared dictionaries. A slotted subclass of a plain base accepted `dynamic = 42` in `vars(instance)`. Line 33 now gives the condition. Line 34 keeps the full usage advice.
- **46 and CHANGELOG.md 34**. The advice to sort imports with `ruff check --fix` depended on project settings. Each run started with used imports in the order `sys`, `os` and used `--no-cache`. All four commands exited 0. The file order showed which commands sorted the imports.

| Ruff settings | `ruff check --fix` | `ruff check --extend-select I --fix` |
|---|---|---|
| `--isolated` | os, sys | os, sys |
| `[tool.ruff.lint]` with `select = ["F"]` | sys, os | os, sys |

The reworked probe asserts that the old command sorts imports in isolation and leaves them unsorted with F-only settings. It requires the new command to sort in both cases.

## python-testing

| Line | Status | Result or reason |
|---|---|---|
| 8 | taste, no probe | Regression tests, a failing run before a fix, one behavior per test and risk-based coverage are test design choices. |
| 13 | probed | Patching the source left the imported binding intact. Patching the service binding changed the result. |
| 14 | probed | The real function and its autospec both raised `TypeError` on too few or too many arguments. |
| 15 | taste, no probe | Mocking external dependencies keeps the behavior under test real. |
| 16 | probed | A call passed `assert_called_once()` immediately. Only awaiting it made `assert_awaited_once()` pass. |
| 19 | probed | Pytest resumed the fixture after each test. The code after `yield` logged cleanup. |
| 20 | probed | Four tests in two modules logged four default setups, two module setups and one session setup. Cost determines the preferred scope. |
| 21 | probed | An unrequested autouse fixture ran before each test. Explicit injection is a readability preference. |
| 22 | probed | Each case got a distinct writable `Path`. With `tmp_path_retention_policy=failed`, pytest removed both passing cases' directories. After four runs with default settings, the probe checks that pytest kept the last three run directories and removed the first. |
| 25 | probed | Pytest collected eight distinct IDs. `-k "redwood or pair"` selected exactly two. |
| 26 | probed | String, integer and boolean values supplied their own IDs. Explicit IDs named the object and tuple cases. |
| 29 | probed | Pytest read marker settings from `[tool.pytest.ini_options]`. Keeping one config file is policy. |
| 30 | probed | Unknown `slowx` passed with `PytestUnknownMarkWarning`. With `--strict-markers`, collection exited 2. |
| 31 | probed | Registered `slow`, `unit` and `integration` passed together. Adding `slowx` broke strict collection. |
| 32 | probed | `--cov=src --cov-report=term-missing` reported 75% and identified missing line 4. |
| 35 | probed | Default strict mode collected the unmarked async test and failed before its body ran. Both the auto override and TOML setting reached its failing assertion. |
| 36 | probed | A marked async test received the value from `@pytest_asyncio.fixture`. The same async fixture with `@pytest.fixture` caused a setup error. |

## python-patterns

| Line | Status | Result or reason |
|---|---|---|
| 8 | taste, no probe | The skill gives direct recommendations to keep it short. |
| 14 | probed | Runtime hints resolved both union members for the argument and optional return. Syntax preference is policy. |
| 15 | probed | A runtime-checkable protocol accepted an unrelated class with the method and rejected a string. |
| 16 | probed | Only the plain dataclass allowed field assignment. Choice of record type and validation library is policy. |
| 17 | probed | Explicit chaining set the cause. Implicit chaining printed “During handling”. `from None` hid the original error while retaining its context. |
| 18 | probed | `wraps` restored the name, docstring and inspected signature on a generic wrapper. |
| 19 | probed | `Path` joined a directory and filename, wrote the file and read its contents back. |
| 23 | probed | Hyphenated import syntax failed, dynamic loading worked and ordinary snake_case import worked. Distribution and CLI names are policy. |
| 28 | probed | A later call saw both items added by an earlier call. |
| 29 | probed | Calling the list-default example without arguments reused the modified list. |
| 30 | probed | Omission and explicit `None` produced distinct lists in the corrected example. |
| 31 | probed | The conditional created a fresh empty list while preserving a supplied empty list by identity. |
| 33 | probed | The slotted class without a dictionary rejected an extra attribute. Inherited and declared dictionaries both allowed it. |
| 34 | taste, no probe | Restricting slots to fixed, memory-sensitive classes is a design choice. |
| 36 | probed | The instance exposed `_Class__double_leading`. Reading the unmangled name raised `AttributeError`. |
| 37 | probed | Base and child values survived a pickle round trip separately. Only patching the base's mangled name changed its getter. |
| 39 | probed | Overloaded equality matched `None` while the identity check rejected the object. |
| 42 | probed | `isinstance` accepted a subclass whose exact type differed. Avoiding wildcard imports is policy. |
| 46 | probed | Ruff formatted an assignment, reported and removed an unused import, and sorted used imports as shown above. Requiring annotations is policy. |
| 50 | probed | A missing key raised `KeyError` on indexing and returned `None` via `.get()`. Startup timing is policy. |
| 51 | probed | Loading the local `.env` populated two keys in an empty environment. Development-only use and excluding the file from Git are policy. |
| 52 | probed | `bandit -r src/` passed a clean nested file, then reported B101 at line 2 after an assertion was added. |

## Historical checks

Both skills carry a 2026-12-29 facts checked date. The current interpreter and test runner cannot establish when behavior changed.

- **python-patterns 14**. [Python 3.10 release notes](https://docs.python.org/3/whatsnew/3.10.html#pep-604-new-type-union-operator) record the new union operator.
- **python-testing 35**. [pytest 8.3.5](https://github.com/pytest-dev/pytest/blob/8.3.5/src/_pytest/python.py) called `async_warn_and_skip`. [pytest 8.4.0](https://github.com/pytest-dev/pytest/blob/8.4.0/src/_pytest/python.py) called `async_fail`.

## Regression evidence

The original marker checks ran without the Python helper. The baseline was 90 passed, 0 failed, 0 skipped in 2.901 seconds.

Without the python-testing date, 101 passed and 1 failed. Adding the date gave 102 passed. Neither run skipped a check. Against the old python-patterns text, 124 passed, 8 failed and 0 skipped. The failures covered four changed lines, three enclosing blocks and the missing date.

All eight text edits in disposable copies exited 1 with `ruling text changed: update the probe or the ruling`.

- Add a prefix, add a suffix or change the middle of python-testing line 30.
- Reverse or split the slots block on python-patterns lines 33 and 34.
- Change `3.12+` to `3.13+` in the quick table (36), change `setuptools` in the reference (32) or change the version heading from `3.12` to `3.13` (16).

Each inverted expectation in `dev/tests/ruling_probes.py` raised `AssertionError`. Each run exited 1 with `FAIL: Python ruling probes` and `151 passed, 1 failed, 0 skipped`. Discarding each copy reverted the change.

| Probe | Failing line |
|---|---|
| `probe_union_annotations_evaluate_at_runtime` | 286 · `assert get_args(hints["value"]) != (str, int)` |
| `probe_slots_block_dynamic_attributes_only_without_instance_dict` | 420 · `assert fixed.name == "fixed" and hasattr(fixed, "__dict__")` |
| `probe_ruff_sorts_used_imports_with_default_and_f_only_config` | 490 · `assert source.read_text() != sorted_source, (config, source.read_text())` |
| `probe_called_once_before_awaited_once` (control) | 95 · `assert asyncio.run(pending) != "payload"` |

The Ruff probe reported `AssertionError: ('isolated', 'import os\nimport sys\n\nprint(os, sys)\n')`.

With a warm uv cache, the unchanged script ran outside the checkout beside an unrelated `pyproject.toml` with `--bad-flag`. It printed 26 behavioral probe names and exited 0 in 3.374 seconds with `rulings.test.sh: 152 passed, 0 failed, 0 skipped`. The shell and web sections matched the originals.

## Build checks

[Design review](../designs/00021-probe-python-rulings-v2-design.md#review-log) and [dispatch timings](../autopilot/ledger/dispatch-metrics.jsonl) cover batch 202612291442. Native Codex used gpt-6.3-astra at high effort for PRD intake (`/root/prd_review`), implementation (`/root/ivan1` through `/root/ivan5`), test authors and adversaries (`/root/tess2`, `/root/tess3`, `/root/devon2`, `/root/devon3`) and cleanup (`/root/deslop3`). Task 2 had one test revision, task 3 had two and task 4 had one ShellCheck fix. The automated test shape checker recognized zero functions in this custom runner. We inspected assertions and ran mutations.

Pat used native Claude CLI, claude-sonnet-5-6 at high effort. Task 2 session `6a348a2c-730b-4b1e-b17c-dcaa995df075` and task 3 session `1c247155-0ac9-4c1e-a609-2f925f7682e4` (one output format retry) reported low findings only. The report separates initial examples from permanent checks and links the old lines. Automatic object IDs and permanent failure of the old Ruff command are outside the contract. The tests require the published command to work. Test-only tasks 1 and 4 and report-only task 5 used the workflow's review exemptions.

## Verification at b24a5f3 on 2026-12-29

`dev/bin/release-checks` exited 0. Both skill checks found zero violations across 15 skills. Compat ran 43 assertions on each of five interpreters with zero failures. Hooks passed 19 checks. Rulings passed 152 with zero failures and zero skips. Autopilot verify returned 3 because its summary parser did not recognize the output. It reported a clean tree and wrote no verification record.

The four additional CI test scripts passed 126 lint, 136 catalog, 22 compat probe and 6 table checks. ShellCheck and Ruff passed. Style checks were clean for tasks 1 through 5. Python split hygiene was clean for 1 through 3 and had no Python candidates for 4 or 5. No task added assumptions.
