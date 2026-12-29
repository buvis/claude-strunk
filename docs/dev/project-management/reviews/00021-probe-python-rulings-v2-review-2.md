---
prd: docs/dev/project-management/prds/wip/00021-probe-python-rulings-v2.md
review: 2
date: 2026-12-29
head_sha: 518df8d1f529fc2647fcdaa6151d59c95f25ed5b
reviewers: alice,blake,bob,eve
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
  eve: available
---

# Review of PRD 00021 v2, cycle 2

Diff range: `577435e5c70aa89b97b83ecf2ca26b76b64f7521..518df8d1f529fc2647fcdaa6151d59c95f25ed5b`

codex_rung_guard: fired (6 codex-implemented task(s)); eve unavailable, doubt lens fell back to claude

## Review summary

All six tasks were complete. Cycle 1 R1-R3 now check default cleanup on run four, a literal list shared across calls and unchanged imports under F-only. No critical or high finding remains. One report correction has two votes.

The stage built the pack and reused verification. A separate run of the adapter took 7.142 seconds and returned `PASS 386 FAIL 0 SKIP 0 EXIT 0`. It counted 43 × 5 compatibility checks, 19 hook checks and 152 ruling checks. Both skill checks found zero violations. The mechanical scan emitted no findings and skipped replay because the diff touched no recognized test function. Neither cycle had a verification queue.

The four reviewers ran separately. The implementation-aware prompts included the full staged context, pack, diff, plan, build evidence and relevant source. The blind prompt contained only the persona, PRD and rubric. Kiro v3 confirmed the selected models at high effort with workspace configuration off. No exhausted route was retried. Native Claude was limited until 2027-01-03 10:00 Prague and Copilot had spent its monthly quota.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [2/4] | ⚪ | The build report still describes the pre-rework probes. Line 16 says the probe "reports the old command's F-only result", but the Ruff probe now asserts `actual == unsorted`. Line 30 cites only the `tmp_path_retention_policy=failed` cleanup and leaves out the new four-run default-retention check. | docs/dev/project-management/reviews/00021-probe-python-rulings-v2-build.md:16 | 6 | ALICE, EVE |
| R2 | [1/4] | 🟡 | I found no disposition list numbering each ruling line of both skills as "probed" or "taste, no probe", with both Ruff cases and a split between what ran and what needs a dated facts check. Neither test file holds it and the `docs/dev/project-management/` paths I tried do not exist here. A task report outside this tree could hold it, but I could not search non-code files. | N/A | Phase 1 (python-patterns) | BLAKE |
| R3 | [1/4] | 🟡 | A caller's activated venv can defeat the "no version pins" intent. `uv run --no-project` uses `VIRTUAL_ENV` as its base and, as I understand uv, reuses packages there that already satisfy an unpinned `--with`. An old pytest would then be probed and a newer one would not turn the check red. The script neither unsets `VIRTUAL_ENV` nor passes `--isolated`. I did not reproduce this. | dev/tests/rulings.test.sh:55 | Phase 0 | BLAKE |
| R4 | [1/4] | ⚪ | The environment cleanup unsets `PYTEST_ADDOPTS` and `PYTEST_PLUGINS` but not `PYTEST_DISABLE_PLUGIN_AUTOLOAD`. A caller who sets it stops pytest-asyncio and pytest-cov from loading, which gives a false red. | dev/tests/rulings.test.sh:54 | Phase 0 | BLAKE |
| R5 | [1/4] | ⚪ | `pytest-cov`, `python-dotenv` and `bandit` are dependencies the PRD does not name (it names pytest, pytest-asyncio and the existing Ruff probe). They do serve the coverage, dotenv and bandit rulings. | dev/tests/rulings.test.sh:55 | Phase 1 | BLAKE |
| R6 | [1/4] | ⚪ | The Ruff probe also asserts what plain `ruff check --fix` does under `--isolated` (it sorts imports). No skill line states this, so a change in Ruff's default rules would turn the release gate red while every ruling stays true. | dev/tests/ruling_probes.py:502 | Phase 1 (python-patterns) | BLAKE |
| R7 | [1/4] | ⚪ | The parametrize ruling tells readers to pass `ids=` for object and tuple params, but no run shows that their automatic ids are unreadable. The probe supplies `ids=` for both, so the premise could become false while the probe stays green. | dev/tests/ruling_probes.py:185 | Phase 1 (python-testing) | BLAKE |
| R8 | [1/4] | ⚪ | The nice-to-have "N probes, 0 failures" line is missing. All 26 Python probes count as a single pass in the shell summary. | dev/tests/rulings.test.sh:58 | general | BLAKE |
| R9 | [1/4] | ⚪ | The default-cleanup probe pins pytest's exact retention count of 3. `runs[-3:]` must all exist and `runs[0]` must be gone after four runs. The skill only says "auto-cleanup", so a future pytest that keeps more or fewer directories would turn the gate red with the ruling still true. | dev/tests/ruling_probes.py:179 | 6 | EVE |

### Auto-dismissed (ledger)

- [BLAKE] 🟡 Nothing was executed because the run rejected every shell call. The script's exit status, the 60-second limit, the scratch-copy mutations and the three inverted-expectation proofs are unverified, so B4, B15 and B16 fail as not evaluable, not as observed failures. | File: dev/tests/rulings.test.sh:1 — Single-voice. The run log and build report supply the verification and scratch evidence intentionally withheld from Blake.
- [BLAKE] 🟡 The inventory is hard-coded in one direction only. A sixth quick-reference row that contradicts the compat table, or a new factual ruling in either Python skill, passes with no probe, although the PRD rationale requires the set to equal the skill text. Only the listed rows and lines are looked up, and nothing enumerates what the skills contain. | File: dev/tests/rulings.test.sh:389 — Single-voice. The PRD covers current lines and edits to guarded text. A future inventory generator is outside this PRD.
- [BLAKE] ⚪ The first failing probe aborts the remaining ones, so one run can hide further false rulings. | File: dev/tests/ruling_probes.py:589 — Single-voice. Contract 2 requires a named assertion or exception. The traceback gives the probe name and exception. The summary is optional.

## Decisions

- R1 fix. Alice and Eve identified stale evidence. The code at lines 168-182 and 507 now checks both results. Correct the report in the tail sweep.
- R2 discard. Single-voice. The build report lists both skills, the Ruff matrix and the dated historical sources. Blake had no access to it.
- R3 discard. Single-voice. A scratch virtual environment with pytest 8.4.0 selected that version instead of 9.2.0. The command has no explicit pins. This limits what the gate detects in an active environment.
- R4 discard. Single-voice. Reproduced with PYTEST_DISABLE_PLUGIN_AUTOLOAD=1. Pytest rejected --cov and the script reported 151 passed and 1 failed. The normal environment passes.
- R5 discard. Single-voice. The design names these tools to exercise coverage, dotenv and Bandit. Each runs in the temporary environment.
- R6 discard. Single-voice. The PRD requires preserving existing assertions. The isolated Ruff control predates this change.
- R7 discard. Single-voice. Line 26 directs users to choose explicit object and tuple IDs. It claims automatic readable IDs only for str, int and bool.
- R8 discard. Single-voice. The summary is optional. The runner prints 26 probe names and the shell counts their combined result.
- R9 discard. Single-voice. The four-run check implements the cleanup test requested in cycle 1. A change to the default count will require a new check.

## Alice

Kiro claude-sonnet-5.6 high, session `sess_0ac0642c-d04f-418a-9dd4-f933a2219d4b`. R1 concerns the old Ruff message. Consolidation uses Eve's fuller wording for the same report correction.

R1: pass
R2: pass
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

## Blake

Kiro claude-sonnet-5.6 high, session `sess_ec9fc458-e8ab-4d1c-849c-94106117318f`. R2-R8 and three ledger matches. The source copy excluded Git, agent instructions and management records. Shell requests were denied. The timed run and the build report supply the evidence for B4, B15 and B16. R2, R3 and R5 explain the remaining concerns.

B1: fail
B2: pass
B3: pass
B4: fail
B5: pass
B6: pass
B7: pass
B8: fail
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

The nested CLI guard refused dispatch 4d3bd36f with exit 3. Native OpenAI gpt-6.3-astra high, session `/root/bob`, reviewed the complete static prompt. No FIX, VERIFY or KNOWN items.

R1: pass
R2: pass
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

## Eve

Kiro listed no Fable model. The substitute used claude-opus-5.5 high in session `sess_fdc61ad5-4194-44be-b7cd-451a07553da8` with Bob's exact prompt. Only the author tag changed for consolidation. FIX R1, KNOWN R9, no VERIFY items.

R1: pass
R2: pass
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

The Gemini helper refused nested dispatch e86e7cf2 with exit 3. No native Gemini CLI was installed. No UI review ran.

## Tail sweep

The decision gate accounted for all nine rows. Task 7 fixed R1 in `4580908`. Ivan ran in `/root/ivan7` on native OpenAI gpt-6.3-astra at low effort, dispatch 3bb0d73f. The classifier selected the mechanical tier. I compared the two corrected statements with the assertions. No assumptions changed.

The documentation task had no red check. The tier skipped the style gate, split check and per-task reviewer. The two-line change skipped the separate cleanup pass. Autopilot recorded 386 passed, 0 failed and 0 skipped at `4580908`. ShellCheck exited 0. The four other CI scripts passed 126, 136, 22 and 6 checks.

Verdict: 9 findings
Tests: 386 passed, 0 failed, 0 skipped (reused from last-verification.json at 055a313)
