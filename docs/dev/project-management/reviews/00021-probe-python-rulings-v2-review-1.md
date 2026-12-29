---
prd: docs/dev/project-management/prds/wip/00021-probe-python-rulings-v2.md
review: 1
date: 2026-12-29
head_sha: 577435e5c70aa89b97b83ecf2ca26b76b64f7521
reviewers: alice,blake,bob,eve
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
  eve: available
dispatch_rows:
  bob: 4d03e1e8
  carl: 31da5133
---

# Review of PRD 00021 v2, cycle 1

Diff range: `9feb4a87d98323134ede7a935ce31281e78fb901..577435e5c70aa89b97b83ecf2ca26b76b64f7521`

codex_rung_guard: fired (5 codex-implemented task(s)); eve unavailable, doubt lens fell back to claude

## Review summary

All five build tasks entered full review. Native Claude reached the weekly limit until 2027-01-03 10:00 Europe/Prague. Copilot reported exhausted monthly quota for Sonnet and no Fable 5. Kiro did not list Fable. Kiro's session metadata confirmed the models and high effort below. Each reviewer had a separate session. The installed rubric calls the five doubt rules D1-D5.

Release checks exited 0. Direct Autopilot verification exited 3 because the gate emits component counts. A temporary adapter ran the same gate, propagated errors and counted 43 × 5 compatibility assertions, 19 hook checks and 152 ruling checks. Both 15-skill checks had zero violations. Autopilot saved the counts at the reviewed commit. The mechanical scan recognized zero pytest test functions. Replay skipped for that reason. No mechanical findings or prior checks.

The consolidation script merged the cleanup and mutable-default findings. I merged the remaining duplicates about the F-only control and intake history. The guard substitute used Bob's prompt. Only its author tag changed for consolidation. Git history checks ran separately, not queued: command shape.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/4] | 🟠 | The `tmp_path` "auto-cleanup" claim is checked only under the non-default `tmp_path_retention_policy=failed`, so a change to pytest's default cleanup would not turn the gate red. By default pytest keeps the last 3 run directories. Add a default-config run with `PYTEST_DEBUG_TEMPROOT` set to a scratch directory, run it 4 times, and assert that the oldest directory is gone. | dev/tests/ruling_probes.py:162 | 2 | ALICE, BLAKE, EVE |
| R2 | [2/4] | 🟠 | The mutable-default probe cannot fail if the fact is false. `def bad(items=shared)` returns the same outer list even if Python re-evaluated defaults on every call, so every `bad()` assertion would still pass. It also does not run the skill's `def bad(items=[])`, although the build report says the list-default example was called. Define the function with a literal `[]` (for example through `exec` of a source string), append on one call, and assert the next call sees the item. | dev/tests/ruling_probes.py:389 | 3 | ALICE, BOB |
| R3 | [3/4] | 🟡 | `assert actual in (unsorted, sorted_source)` is an either-or assert that accepts both outcomes. It therefore does not show that the F-only `pyproject.toml` took effect, and if Ruff ignored that file the F-only case would just repeat the isolated one. Replace it and the `print` with `assert actual == unsorted`, the reproduced failure that justifies `--extend-select I`. | dev/tests/ruling_probes.py:486 | 3 | ALICE, BLAKE, EVE |
| R4 | [1/4] | 🟡 | The hand-kept tuple of 26 probe names repeats every definition, and a new `probe_*` function left out of it would silently never run. Replace the tuple with `[f for name, f in globals().items() if name.startswith("probe_")]`, which keeps the current definition order. | dev/tests/ruling_probes.py:541 | general | ALICE |
| R5 | [1/4] | 🟡 | `check_compat_row` implements HTML-comment hiding a second time, with a `hidden` flag next to the `awk` program in `check_ruling`. Move the `awk` program into a `visible_lines` function, feed the section loop from `done < <(visible_lines "$file")`, and drop the flag logic. | dev/tests/rulings.test.sh:355 | 4 | ALICE |
| R6 | [1/4] | 🟡 | The inventory is not checked for completeness. `check_ruling` only confirms that the listed lines still exist. A new false bullet, table row or sixth quick-reference row outside a guarded block passes. Removing a probe from the run tuple at `dev/tests/ruling_probes.py:541` also leaves its text guard green. The PRD front matter requires the probe set to equal the skill text. | dev/tests/rulings.test.sh:39 | general | BLAKE |
| R7 | [1/4] | 🟡 | I found no numbered "probed" / "taste, no probe" list in the files I read. Nothing there separates what ran from what is only date-stamped for historical clauses such as "since 3.10" and "older pytest skips it". Each skill has only a bare `facts checked` date. I could not list `docs/`, so the list may be in a task report there. | N/A | 3 | BLAKE |
| R8 | [1/4] | 🟡 | Pytest still searches ancestors of the scratch directory for configuration and conftest files. A caller that sets TMPDIR inside a project can change the supposedly unconfigured runs. The reported outside-checkout run tests a different working directory only. | dev/tests/ruling_probes.py:35 | 1 | BOB |
| R9 | [1/4] | 🟡 | The probe runner stops at the first failing probe, so one broken fact hides every later probe's result. On failure it prints a raw traceback, not the `FAIL <name>: <assertion>` line that contract 2 asks for. `dev/bin/verify_compat_probes.py` already has the per-entry try/except loop to copy. | dev/tests/ruling_probes.py:540 | 1 | EVE |
| R10 | [2/4] | 🟡 | The diff rewrites intake discoveries 00015, 00025 and 00026 and the project capsule. None of these belong to PRD 00021. The plan's `Scope:` says "Finish PRD 00021 v2". This is possible scope creep on the feature branch. | docs/dev/project-management/intake/new/00025-decide-install-channel/discovery.md | general | BOB, EVE |
| R11 | [1/4] | ⚪ | Nothing was executed because every Bash call was rejected in this run, and no `Test gate` block was supplied. These are unverified: script and `release-checks` exit 0, the under-60s run time, the scratch-copy mutation checks, the three probe inversions and their report, and whether earlier assertions were preserved. The findings come from reading the code, and B4, B15 and B16 fail for lack of evidence. | dev/tests/rulings.test.sh | general | BLAKE |
| R12 | [1/4] | ⚪ | `check_compat_row` calls `check_ruling` after its own scoped loop has already matched the exact row and skipped HTML comments. The extra `rg -x` and block check repeat work the loop has done. | dev/tests/rulings.test.sh:376 | 4 | EVE |

## Decisions

- R1 fix. Exercise default cleanup under a private temporary root as well as configured cleanup. In a scratch run the first path survived three runs and disappeared on run four.
- R2 fix. Use the literal list default. Replacing bad with a function that simply returns shared still passed the old probe.
- R3 fix. Require unsorted imports under the old command with F-only selected. This distinguishes the negative control from the successful isolated sort.
- R4 discard. Single-voice. The current tuple includes all 26 probes. Automatic discovery changes the design for a hypothetical new probe.
- R5 discard. Single-voice. The section scan tracks headings and the separate literal guard checks the complete text. Both skip comments.
- R6 discard. Single-voice. The PRD covers current lines and edits to guarded text. A future inventory generator is outside this PRD.
- R7 discard. Single-voice. The build report lists both skills by line and dates the historical checks. Blake had no access to that report.
- R8 discard. Single-voice. Reproduced with TMPDIR under an unrelated pyproject.toml containing --bad-flag. Pytest exited 4. The normal outside-checkout run passes. The decision gate excludes a single medium finding from rework.
- R9 discard. Single-voice. Contract 2 requires a named assertion or exception. The traceback gives the probe name and exception. The summary is optional.
- R10 discard. The three intake commits came from master via b24a5f3. The capsule belongs to Autopilot catchup. Neither needs a product edit.
- R11 discard. Single-voice. The run log and build report supply the verification and scratch evidence intentionally withheld from Blake.
- R12 discard. Single-voice. The PRD explicitly requires rg -F -x -q for each row in addition to the heading check.

## Alice

Kiro claude-sonnet-5.6 high, session `sess_e1c2fb38-94e8-4972-9de3-f87d121c70e9`. Kiro denied the staged context, diff and pack in the ignored scratch directory. Alice read the tracked PRD, plan, design, build results, tests, skills and changelog, and compared the original script and skill in the master checkout. Findings R1-R5.

R1: pass
R2: fail
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: fail
R10: pass
R11: pass
R12: pass
R13: pass

## Blake

Kiro claude-sonnet-5.6 high, session `sess_802291c2-73a2-44aa-b2c1-a453cc5b7e45`. The blind prompt contained the PRD and rubric. The source snapshot excluded Git history, instructions and management records. Command and web requests were denied. Findings R1, R3, R6, R7 and R11.

B1: fail
B2: pass
B3: pass
B4: fail
B5: pass
B6: pass
B7: pass
B8: pass
B9: pass
B10: pass
B11: pass
B12: pass
B13: pass
B14: pass
B15: fail
B16: fail
B17: pass
B18: pass
B19: pass

## Bob

The CLI refused nested dispatch (exit 3). Native OpenAI gpt-6.3-astra high, isolated session `/root/bob`, read the complete static prompt. FIX R2 and R8. VERIFY R10 against master. No KNOWN items.

R1: fail
R2: fail
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: fail
R10: pass
R11: pass
R12: pass
R13: pass
D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Eve

Kiro claude-opus-5.5 high, session `sess_f52a93a3-ec98-429b-afbb-1b1716dd2e4c`, ran the same inlined doubt and de-slop prompt as Bob. FIX R3, R9 and R12. VERIFY R10 against Git history. KNOWN R1 because the design specifies configured cleanup. The PRD also calls for testing the published fact.

R1: pass
R2: fail
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: pass
R10: pass
R11: pass
R12: pass
R13: pass
D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

Gemini helper refused nested dispatch (exit 3). No UI review ran. No permanent model rejection.

## Rework evidence

Task 6 grouped R1-R3. Ivan ran on native OpenAI gpt-6.3-astra at medium effort in `/root/ivan6`. Commit `2b0e501` added the three checks. Isolated Ruff reported B006 for the intentional mutable default. One feedback retry moved the example to a fixed Python child fixture in `055a313`. No skill text runs as code. No new assumptions.

Pat ran on Kiro claude-sonnet-5.6 at high effort in `sess_e57ff849-3f0c-4233-b454-ec6316b1fdec`. Pat confirmed all three closures. I kept the isolated child over the low-priority suggestion to call `exec` in the helper. Three separate scratch mutations raised `AssertionError` and exited 1. They kept four temporary directories, returned a fresh list and enabled I with F respectively.

At `055a313`, Autopilot again recorded 386 passed, 0 failed and 0 skipped. The other four CI scripts passed 290 checks. ShellCheck, isolated Ruff, style limits and split hygiene passed. The optional user-wide Ruff configuration reported 117 findings, up from 116 before rework. It flags assertions in tests. No repository rule or suppression changed.

Verdict: 12 findings
Tests: 386 passed, 0 failed, 0 skipped (reused from last-verification.json at 577435e)
