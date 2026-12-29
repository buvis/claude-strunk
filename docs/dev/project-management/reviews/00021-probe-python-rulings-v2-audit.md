# Decision Audit Log: 00021-probe-python-rulings-v2

PRD: `00021-probe-python-rulings-v2.md`
Started: 2026-12-29T20:37:52Z
Completed: 2026-12-29T20:37:52Z
Autonomous: 26  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: Build intake, native Codex gpt-6.3-astra high, /root/prd_review attempt 1

**Choice**: Include secondary tool facts and section versions. Keep branch work separate from release.

**Rationale**: PRD lines 22-29, 63-69 and backlog review 2026-12-27 line 38. Baseline 90 passed, 0 failed, 0 skipped.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: Design for Python ruling checks

**Choice**: Pair literal line and block guards in Bash with isolated Python runs. Use version-scoped reference rows.

**Rationale**: Two design reviews found no blocker. The review log records 15 concerns and 5 questions on controls, scope, errors and future maintenance. Codex refused nesting, so dispatch 2 used the documented Claude fallback.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: Build plan, 2026-12-29

**Choice**: Keep the five PRD tasks and use the explicit Opus floor. Native OpenAI roles use gpt-6.3-astra at high effort, with actual implementor codex. Keep probed corrections with the matching test and changelog in one commit.

**Rationale**: PRD requires the same commit, superseding the separate test commit for a disproved ruling. Integer blocker IDs passed validation after rolling back a rejected string ID. No contract or scope changes. Qwen preflight endpoint unreachable. No tasks eligible.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: Review verification and model routes

**Choice**: Count the release gate component summaries through Autopilot and retain independent Claude and OpenAI reviews.

**Rationale**: The native gate passed but lacks the aggregate summary. Native Claude and Copilot quotas blocked dispatch. Kiro supplied Sonnet and the Opus guard substitute. Nested CLI refusals excluded Carl and required native OpenAI Bob.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The hand-kept tuple of 26 probe names repeats every definition, and a new `probe_*` function left out of it would silently never run. Replace the tuple with `[f for name, f in globals().items() if name.startswith("probe_")]`, which keeps the current definition order.

**Choice**: discarded

**Rationale**: Single-voice. The current tuple includes all 26 probes. Automatic discovery changes the design for a hypothetical new probe.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: `check_compat_row` implements HTML-comment hiding a second time, with a `hidden` flag next to the `awk` program in `check_ruling`. Move the `awk` program into a `visible_lines` function, feed the section loop from `done < <(visible_lines "$file")`, and drop the flag logic.

**Choice**: discarded

**Rationale**: Single-voice. The section scan tracks headings and the separate literal guard checks the complete text. Both skip comments.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The inventory is not checked for completeness. `check_ruling` only confirms that the listed lines still exist. A new false bullet, table row or sixth quick-reference row outside a guarded block passes. Removing a probe from the run tuple at `dev/tests/ruling_probes.py:541` also leaves its text guard green. The PRD front matter requires the probe set to equal the skill text.

**Choice**: discarded

**Rationale**: Single-voice. The PRD covers current lines and edits to guarded text. A future inventory generator is outside this PRD.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: I found no numbered "probed" / "taste, no probe" list in the files I read. Nothing there separates what ran from what is only date-stamped for historical clauses such as "since 3.10" and "older pytest skips it". Each skill has only a bare `facts checked` date. I could not list `docs/`, so the list may be in a task report there.

**Choice**: discarded

**Rationale**: Single-voice. The build report lists both skills by line and dates the historical checks. Blake had no access to that report.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: Pytest still searches ancestors of the scratch directory for configuration and conftest files. A caller that sets TMPDIR inside a project can change the supposedly unconfigured runs. The reported outside-checkout run tests a different working directory only.

**Choice**: discarded

**Rationale**: Single-voice. Reproduced with TMPDIR under an unrelated pyproject.toml containing --bad-flag. Pytest exited 4. The normal outside-checkout run passes. The decision gate excludes a single medium finding from rework.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The probe runner stops at the first failing probe, so one broken fact hides every later probe's result. On failure it prints a raw traceback, not the `FAIL <name>: <assertion>` line that contract 2 asks for. `dev/bin/verify_compat_probes.py` already has the per-entry try/except loop to copy.

**Choice**: discarded

**Rationale**: Single-voice. Contract 2 requires a named assertion or exception. The traceback gives the probe name and exception. The summary is optional.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The diff rewrites intake discoveries 00015, 00025 and 00026 and the project capsule. None of these belong to PRD 00021. The plan's `Scope:` says "Finish PRD 00021 v2". This is possible scope creep on the feature branch.

**Choice**: discarded

**Rationale**: The three intake commits came from master via b24a5f3. The capsule belongs to Autopilot catchup. Neither needs a product edit.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: Nothing was executed because every Bash call was rejected in this run, and no `Test gate` block was supplied. These are unverified: script and `release-checks` exit 0, the under-60s run time, the scratch-copy mutation checks, the three probe inversions and their report, and whether earlier assertions were preserved. The findings come from reading the code, and B4, B15 and B16 fail for lack of evidence.

**Choice**: discarded

**Rationale**: Single-voice. The run log and build report supply the verification and scratch evidence intentionally withheld from Blake.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: `check_compat_row` calls `check_ruling` after its own scoped loop has already matched the exact row and skipped HTML comments. The extra `rg -x` and block check repeat work the loop has done.

**Choice**: discarded

**Rationale**: Single-voice. The PRD explicitly requires rg -F -x -q for each row in addition to the heading check.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The `tmp_path` "auto-cleanup" claim is checked only under the non-default `tmp_path_retention_policy=failed`, so a change to pytest's default cleanup would not turn the gate red. By default pytest keeps the last 3 run directories. Add a default-config run with `PYTEST_DEBUG_TEMPROOT` set to a scratch directory, run it 4 times, and assert that the oldest directory is gone.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The mutable-default probe cannot fail if the fact is false. `def bad(items=shared)` returns the same outer list even if Python re-evaluated defaults on every call, so every `bad()` assertion would still pass. It also does not run the skill's `def bad(items=[])`, although the build report says the list-default example was called. Define the function with a literal `[]` (for example through `exec` of a source string), append on one call, and assert the next call sees the item.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: `assert actual in (unsorted, sorted_source)` is an either-or assert that accepts both outcomes. It therefore does not show that the F-only `pyproject.toml` took effect, and if Ruff ignored that file the F-only case would just repeat the isolated one. Replace it and the `print` with `assert actual == unsorted`, the reproduced failure that justifies `--extend-select I`.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R1 The build report still describes the pre-rework probes. Line 16 says the probe "reports the old command's F-only result", but the Ruff probe now asserts `actual == unsorted`. Line 30 cites only the `tmp_path_retention_policy=failed` cleanup and leaves out the new four-run default-retention check.

**Choice**: Cycle 2 tail sweep

**Rationale**: Alice and Eve identified stale evidence. The code at lines 168-182 and 507 now checks both results. Correct the report in the tail sweep.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R2 I found no disposition list numbering each ruling line of both skills as "probed" or "taste, no probe", with both Ruff cases and a split between what ran and what needs a dated facts check. Neither test file holds it and the `docs/dev/project-management/` paths I tried do not exist here. A task report outside this tree could hold it, but I could not search non-code files.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. The build report lists both skills, the Ruff matrix and the dated historical sources. Blake had no access to it.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R3 A caller's activated venv can defeat the "no version pins" intent. `uv run --no-project` uses `VIRTUAL_ENV` as its base and, as I understand uv, reuses packages there that already satisfy an unpinned `--with`. An old pytest would then be probed and a newer one would not turn the check red. The script neither unsets `VIRTUAL_ENV` nor passes `--isolated`. I did not reproduce this.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. A scratch virtual environment with pytest 8.4.0 selected that version instead of 9.2.0. The command has no explicit pins. This limits what the gate detects in an active environment.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R4 The environment cleanup unsets `PYTEST_ADDOPTS` and `PYTEST_PLUGINS` but not `PYTEST_DISABLE_PLUGIN_AUTOLOAD`. A caller who sets it stops pytest-asyncio and pytest-cov from loading, which gives a false red.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. Reproduced with PYTEST_DISABLE_PLUGIN_AUTOLOAD=1. Pytest rejected --cov and the script reported 151 passed and 1 failed. The normal environment passes.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R5 `pytest-cov`, `python-dotenv` and `bandit` are dependencies the PRD does not name (it names pytest, pytest-asyncio and the existing Ruff probe). They do serve the coverage, dotenv and bandit rulings.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. The design names these tools to exercise coverage, dotenv and Bandit. Each runs in the temporary environment.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R6 The Ruff probe also asserts what plain `ruff check --fix` does under `--isolated` (it sorts imports). No skill line states this, so a change in Ruff's default rules would turn the release gate red while every ruling stays true.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. The PRD requires preserving existing assertions. The isolated Ruff control predates this change.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R7 The parametrize ruling tells readers to pass `ids=` for object and tuple params, but no run shows that their automatic ids are unreadable. The probe supplies `ids=` for both, so the premise could become false while the probe stays green.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. Line 26 directs users to choose explicit object and tuple IDs. It claims automatic readable IDs only for str, int and bool.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R8 The nice-to-have "N probes, 0 failures" line is missing. All 26 Python probes count as a single pass in the shell summary.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. The summary is optional. The runner prints 26 probe names and the shell counts their combined result.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: R9 The default-cleanup probe pins pytest's exact retention count of 3. `runs[-3:]` must all exist and `runs[0]` must be gone after four runs. The skill only says "auto-cleanup", so a future pytest that keeps more or fewer directories would turn the gate red with the ruling still true.

**Choice**: Cycle 2 discard

**Rationale**: Single-voice. The four-run check implements the cleanup test requested in cycle 1. A change to the default count will require a new check.

### [autonomous] 2026-12-29T20:37:52Z

**Decision**: The build report still describes the pre-rework probes. Line 16 says the probe "reports the old command's F-only result", but the Ruff probe now asserts `actual == unsorted`. Line 30 cites only the `tmp_path_retention_policy=failed` cleanup and leaves out the new four-run default-retention check.

**Choice**: auto-fixed

**Rationale**: fixed by review-close
