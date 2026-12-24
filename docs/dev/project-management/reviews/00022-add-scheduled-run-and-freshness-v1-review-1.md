---
prd: docs/dev/project-management/prds/wip/00022-add-scheduled-run-and-freshness-v1.md
review: 1
date: 2026-12-24
head_sha: b3ee08673094602cfc585a1ed0da3683b4fd5adf
codex_thread_id: 01a2a8bc-45b6-7da1-be20-0c8e3eaa2862
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: 04939eeb
  carl: 907828cc
  carl_retry: 68a92115
---

# Review: 00022-add-scheduled-run-and-freshness-v1

Diff range: `bfad0efce5dd1f3bc1fe0cd5a9dbd31af2c8fbc5..b3ee08673094602cfc585a1ed0da3683b4fd5adf`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 4 completed tasks (full review, cycle 1)
PRDs checked: 00022-add-scheduled-run-and-freshness-v1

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
| R1 | [3/3] | 🟡 | A malformed `VERIFY_COMPAT_TODAY` fails open. `2027/11/01` makes both integer comparisons fail, the matrix runs and the driver exits 0; `2027-11-1` compares as a smaller integer and passes silently. Reject any value that does not match YYYY-MM-DD with a message that names the variable, and add a regression test | dev/bin/verify-compat:21 | 1 | ALICE, BLAKE, BOB |
| R2 | [3/3] | 🟡 | The PRD asks for one constant (the floor end date), but the script holds two: `floor_warn` is a hand-computed "floor_end minus 90 days" and nothing checks that they agree. If a later floor raise changes only `floor_end`, the warning window is silently wrong. Derive the warning date from `floor_end` | dev/bin/verify-compat:20 | 1 | ALICE, BLAKE, BOB |
| R3 | [3/3] | 🟡 | An impossible or malformed `LINT_SKILLS_TODAY` stops the linter with no message that names the variable; for an impossible date (`2027-02-30`) there is no output at all. Validate the format and the calendar date, report the offending value, and test both failure paths | dev/bin/lint-skills:292 | 2 | ALICE, BLAKE, BOB |
| R4 | [2/3] | 🟡 | The stamp pattern is not anchored to a whole line, so a stamp quoted in prose is also aged and can fail the lint. The spec says "a stamp line in that form". Anchor the expression to the entire line and test that prose containing an old example passes | dev/bin/lint-skills:276 | 2 | BLAKE, BOB |
| R5 | [2/3] | ⚪ | A mistyped stamp such as `<!-- facts checked: 2026-12-2 -->` or `<!--facts checked: 2026-12-22-->` does not match the regex, so the skill counts as unstamped and never expires. Report a comment line that starts as a facts-checked stamp but is not in the exact form | dev/bin/lint-skills:276 | 2 | ALICE, BLAKE |
| R6 | [2/3] | ⚪ | A future-dated stamp (for example the typo `2062-12-22`) passes until a year after that date, so it postpones the freshness check with no signal | dev/bin/lint-skills:283 | 2 | BLAKE, BOB |
| R7 | [2/3] | ⚪ | Row 1 of the invariant status table still lists PRD 00022 (date stamps) as an open gap, although this diff delivers the stamps and their lint rule. The file says "Update a row when its PRD is done" | docs/invariants.md:9 | 3 | ALICE, BLAKE |
| R8 | [2/3] | ⚪ | AGENTS.md says the linter fails "365 days after" the stamp date, but a stamp exactly 365 days old passes and the failure starts on day 366. Change it to "More than 365 days after" | AGENTS.md:47 | 3 | BLAKE, BOB |
| R9 | [1/3] | 🟡 | The pre-window case passes against the old driver and would accept an early successful exit that skips the matrix. Assert the matrix summary and pair this case with the first warning day in one boundary test. | dev/tests/verify-compat-probes.test.sh:298 | 1 | BOB |
| R10 | [1/3] | 🟡 | The fresh-stamp and 365-day acceptance cases pass against the old linter. Pair accepted and rejected dates in each boundary test so removing freshness enforcement makes the test fail. | dev/tests/lint-skills.test.sh:232 | 2 | BOB |
| R11 | [1/3] | 🟡 | The stamp tests run the same linter invocation separately for exit status and diagnostic assertions. Capture both once per fixture and check the captured result. | dev/tests/lint-skills.test.sh:223 | 2 | BOB |
| R12 | [1/3] | ⚪ | The system-clock path of the floor check is untested: every date case sets `VERIFY_COMPAT_TODAY`, so replacing the `$(date +%F)` fallback with a fixed pre-window date would still pass all tests. Add a case that leaves the variable unset and puts a stub `date` on PATH that returns a date after the end | dev/tests/verify-compat-probes.test.sh:285 | 1 | ALICE |
| R13 | [1/3] | ⚪ | The 90-day warning is a plain stderr line. A weekly run stays green and nobody is told unless someone opens the log. The spec asks only for the line | dev/bin/verify-compat:26 | 1 | BLAKE |
| R14 | [1/3] | ⚪ | GitHub disables scheduled workflows in a public repo after 60 days without activity (from the reviewer's own knowledge, not checked). A quiet repo could then lose the weekly run that the seven-day success criterion depends on | .github/workflows/lint.yml:6 | 4 | BLAKE |
| R15 | [1/3] | ⚪ | Confirm the weekly trigger runs the complete gate. Inspect the first Monday scheduled workflow run and verify that the probe matrix executes and propagates failures. | .github/workflows/lint.yml:6 | 4 | BOB |

Consolidation note: `consolidate_findings.py` gave 19 rows. The orchestrator then merged rows that name one defect at one place but that the script kept apart: Bob's `VERIFY_COMPAT_TODAY` row into R1, Blake's one-constant row into R2, Bob's `LINT_SKILLS_TODAY` row into R3, Blake's and Bob's anchoring rows into R4. The script had folded Blake's future-date finding into the mistyped-stamp row; it is counted in R6 with Bob's. A merged row takes the highest severity of its sources.

## Evidence run by the orchestrator

- Success criterion: `VERIFY_COMPAT_TODAY=2027-11-01 dev/bin/release-checks` gave exit 1 and the expiry line with the compat-table path. This closes Bob's first VERIFY item.
- R1 is confirmed. `VERIFY_COMPAT_TODAY=garbage` printed two `integer expected` errors, ran the matrix and gave exit 0.
- R3 is confirmed in part. `LINT_SKILLS_TODAY=garbage` gave exit 1 with a raw shell arithmetic error that does not name the variable. Blake ran the `2027-02-30` case.
- R5 and R6 are confirmed on scratch skills (`docs/dev/tmp/evidence_00022.py`): `2024-1-2`, `soon`, a stamp with no spaces, and `2099-01-01` all gave exit 0. The fresh and stale controls gave 0 and 1.

## Alice

Consensus lens, implementation-aware. Findings: R2 (🟡), R1, R3, R5, R7, R12 (⚪).

```
R1: fail
R2: pass
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: pass
R10: fail
R11: pass
R12: pass
R13: pass
```

## Blake

Blind lens, PRD-only. Findings: R2 (🟡), R1, R3, R4, R5, R6, R7, R8, R13, R14 (⚪).

```
B1: pass
B2: fail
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

## Bob

Doubt lens (D1-D5) plus de-slop, via codex.

FIX: R1, R2, R3, R4, R9, R10, R11 (🟡), R8 (⚪).
VERIFY: the expired gate run (done, see Evidence); R15 (⚪). R15 is not queued: it names no project command (it needs the first scheduled run on GitHub).
KNOWN: R6 (⚪); Bob rated it as an additional policy.

```
R1: fail
R2: fail
R3: pass
R4: pass
R6: pass
R7: fail
R8: pass
R9: fail
R10: fail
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

Verdict: 15 findings
Tests: 266 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 14 skills 0 violations, check-catalog 14 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures, hooks.test.sh 19 passed, rulings.test.sh 18 passed; run separately: check-catalog.test.sh 136 passed, lint-skills.test.sh 69 passed, verify-compat-probes.test.sh 18 passed, verify-compat-table-crosscheck.test.sh 6 passed)
