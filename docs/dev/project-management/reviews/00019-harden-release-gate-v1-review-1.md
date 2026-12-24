---
prd: docs/dev/project-management/prds/wip/00019-harden-release-gate-v1.md
review: 1
date: 2026-12-24
head_sha: 963d3539a121196af778e745ac7fd221224862ec
codex_thread_id: 01a2a86f-e24f-7fd3-86a8-93fa707ca0a7
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: f8007aa6
  carl: e3a0d4e8
  carl_retry: 72d59290
---

# Review: 00019-harden-release-gate-v1

Diff range: `04a7323d0a7e350fb7c7836862ef57e064771e21..963d3539a121196af778e745ac7fd221224862ec`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 5 completed tasks (full review, cycle 1)
PRDs checked: 00019-harden-release-gate-v1

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens, legacy engine)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop)
- Carl: ❌ Failed (gemini via copilot backend: `Model "gemini-3.8-flash" is not available.`, exit 1 on the first dispatch and on the one retry; runtime failure, not exit 4, so not latched for the batch)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

Mechanical checks: no tautological test shapes; fail-first replay skipped (this project has no pytest suite, so no `--replay-cmd` was passed). No carry-forward checks (cycle 1).

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/3] | 🟡 | Nothing tests that release-checks runs rulings.test.sh: deleting dev/bin/release-checks:29 leaves every lint-skills.test.sh case passing, because only the hooks stub is ever made to fail. Add a failing-stub case for rulings.test.sh like the hooks one, and name both new gates in the header comment at dev/tests/lint-skills.test.sh:3-4 | dev/tests/lint-skills.test.sh:271 | 4 | ALICE, BLAKE, BOB |
| R2 | [2/3] | 🟡 | CI now runs hooks.test.sh and rulings.test.sh twice: once inside release-checks (lint.yml:18) and again in their own steps. Delete the two steps at lint.yml:27-30 and add the hook and ruling tests to the step name at lint.yml:17 | .github/workflows/lint.yml:27 | 4 | ALICE, BLAKE |
| R3 | [2/3] | 🟡 | README still says the pre-release checks need only jq and uv. They now run the hook and ruling tests, which also need rg and python3, so update the sentence | README.md:73 | 4 | ALICE, BLAKE |
| R4 | [2/3] | 🟡 | hooks.test.sh now runs in the release gate on the owner's machine, but its first hook run inherits STRUNK_NO_DOCTRINE. With the documented opt-out exported, the hook prints nothing and the release is blocked. Unset the variable at the top of the test (the opt-out case at line 44 sets it itself) | dev/tests/hooks.test.sh:41 | 4 | ALICE, BLAKE |
| R5 | [2/3] | ⚪ | The matrix comment says the test uses the same typing_extensions flags as dev/bin/verify-compat. The driver now pins ==4.16.0 and the test (line 57) does not, so the comment is false and the test can exercise a different helper version than the gate. Pin the test too or correct the comment | dev/tests/verify-compat-probes.test.sh:34 | 3 | ALICE, BLAKE |
| R6 | [1/3] | 🟡 | The invariant table attributes the new release checks to the older commit `e02e37f`. Date the updated row separately to preserve the historical record. | docs/invariants.md:17 | general | BOB |
| R7 | [1/3] | 🟡 | The CI step name lists only the previous checks. Simplify it to `release checks` so future gate additions cannot make the list stale. | .github/workflows/lint.yml:17 | 4 | BOB |
| R8 | [1/3] | ⚪ | The release-checks header says only hooks.test.sh needs rg, but rulings.test.sh also calls rg (dev/tests/rulings.test.sh:32 and :88-93) | dev/bin/release-checks:6 | 4 | ALICE |
| R9 | [1/3] | ⚪ | The gate now runs pytest and pytest-asyncio unpinned, so a new upstream release or a cold cache with no network can block a release. | dev/tests/rulings.test.sh:35 | 4 | BLAKE |
| R10 | [1/3] | ⚪ | The spec says the new lint cases are built with `make_skill`. The two description cases write the fixture with `printf`, because `make_skill` hard-codes a valid description. | dev/tests/lint-skills.test.sh:161 | 1 | BLAKE |
| R11 | [1/3] | ⚪ | The supplied results omit the five required mutation outcomes. Disable each targeted lint rule independently in a scratch copy and record which matching fixture fails. | dev/tests/lint-skills.test.sh:153 | 1 | BOB |
| R12 | [1/3] | ⚪ | The supplied results omit the empty-doctrine acceptance check. Run the hook suite in a scratch copy with an empty doctrine file and confirm the named nonempty check fails. | dev/tests/hooks.test.sh:49 | 2 | BOB |

Consolidation note: `consolidate_findings.py` merged R5 after line-suffix stripping (`verify-compat-probes.test.sh:34` with `:57`).

## Evidence run by the orchestrator

All on scratch copies of the repo; no real file was changed.

- Control, no mutation: `lint-skills.test.sh` 34 passed, 0 failed.
- R11 is answered. Six mutations of `dev/bin/lint-skills` (trigger phrase, description length, references path, slash command, skipped level, bare-digit sibling), one at a time: each gave exit 1 with exactly 2 failures, and both named the matching rule.
- R12 is answered. With an empty `hooks/doctrine.txt`, `hooks.test.sh` gave exit 1 with one failure, "the doctrine is not empty".
- R4 is confirmed. With `STRUNK_NO_DOCTRINE=1` exported, `hooks.test.sh` gave exit 1 with 2 failures ("the hook prints the doctrine text", "the hook does not import Python files from the working directory").

## Alice

Consensus lens, implementation-aware. Findings: R1, R2, R3 (🟡), R4, R5, R8 (⚪).

```
R1: fail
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
```

## Blake

Blind lens, PRD-only. Findings: R4 (🟡), R1, R2, R3, R5, R9, R10 (⚪).

```
B1: pass
B2: pass
B3: pass
B4: pass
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
B15: pass
B16: pass
B17: pass
B18: pass
B19: pass
```

Blake's stated limit: warden refused three test scripts in his session, so he checked them by reading. The orchestrator ran all of them (see Tests).

## Bob

Doubt lens (D1-D5) plus de-slop, via codex.

FIX: R1, R6, R7 (🟡).
VERIFY: R11, R12 (⚪), both run this cycle (see the evidence section). Not queued: the text names no single exact command.
KNOWN: (none).

```
R1: fail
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
```

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

Carl: failed (gemini via copilot backend, model `gemini-3.8-flash` not available; exit 1 on the first dispatch and on the one retry). No output was produced and none was consolidated. The UI/design lens is absent this cycle; the diff has no UI surface.

Verdict: 12 findings
Tests: 91 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 14 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures, hooks.test.sh 19 passed, rulings.test.sh 18 passed; run separately: lint-skills.test.sh 34 passed, verify-compat-probes.test.sh 14 passed, verify-compat-table-crosscheck.test.sh 6 passed)
