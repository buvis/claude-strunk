---
prd: docs/dev/project-management/prds/wip/00016-fix-testing-rulings-v1.md
review: 1
date: 2026-12-24
head_sha: 8fcaffdefb491f6d3644b5dab2747c87236ed7fc
codex_thread_id: 01a2a81a-3872-7f40-83e0-590610c7f5a4
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: 8dea8d12
  carl: 2f7c9905
---

# Review: 00016-fix-testing-rulings-v1

Diff range: `b2b5ae9bb846adf3edb77e2795ad9f010c2a719f..8fcaffdefb491f6d3644b5dab2747c87236ed7fc`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 6 completed tasks (full review, cycle 1)
PRDs checked: 00016-fix-testing-rulings-v1

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens, legacy engine)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop)
- Carl: ❌ Failed (gemini via copilot backend: `Model "gemini-3.8-flash" is not available.`, exit 1 on both the first dispatch and the one retry; runtime failure, not exit 4, so not latched for the batch)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/3] | 🟡 | The `--strict-markers` check accepts any non-zero exit, so a usage error or a uv failure on that call also counts as a pass. It matches the PRD wording, but capturing the output and also asserting that it names `slowx` would bind the failure to the marker | dev/tests/rulings.test.sh:73 | 1 | ALICE, BLAKE, BOB |
| R2 | [3/3] | 🟡 | The header says "Needs uv and rg", but the script never calls rg because the text checks use bash substring matching (the PRD named `rg -F`, and the behaviour is the same). Change it to "Needs uv." | dev/tests/rulings.test.sh:3 | 1 | ALICE, BLAKE, BOB |
| R3 | [2/3] | 🟡 | The case 1 probe does not test the ruling "does not run". The body is `assert False`, so `lacks "1 passed"` cannot realistically fail. If strict mode started running unmarked async tests, the output would be `collected 1 item` and `1 failed`, and both case 1 checks would still pass. Keep the PRD checks and add `check "strict mode does not run the coroutine" contains "$unmarked_out" "async def functions are not natively supported"` | dev/tests/rulings.test.sh:47 | 1 | ALICE, BOB |
| R4 | [2/3] | 🟡 | The frontmatter description still says "Covers TDD", but this diff removed the only TDD ruling from the body. The PRD limited edits to the named lines, so drop "TDD" as a follow-up | skills/python-testing/SKILL.md:3 | general | ALICE, BLAKE |
| R5 | [2/3] | ⚪ | The CHANGELOG says the test "fails rather than being silently skipped", but the old ruling said "silently not collected". Use that wording so the entry describes the actual correction | CHANGELOG.md:21 | 3 | ALICE, BLAKE |
| R6 | [1/3] | 🟡 | The python-testing entry covers only the async and marker fixes. It leaves out the line 8 change that dropped the TDD mandate and the 80% coverage target, the change users will notice most. | CHANGELOG.md:12 | 3 | BLAKE |
| R7 | [1/3] | ⚪ | The new ruling also states "older pytest skips it with a warning". No probe or `facts checked` date covers this (AGENTS.md invariant 1), although a pinned `--with pytest==8.3.5` case could. The PRD only asked for current-pytest probes | skills/python-testing/SKILL.md:35 | 3 | ALICE |
| R8 | [1/3] | ⚪ | Rows 1 and 3 still list PRD 00016 as an open gap (first probes, coverage and TDD conflicts). The file says to update a row when its PRD is done, so do this when 00016 closes | docs/invariants.md:9 | general | ALICE |
| R9 | [1/3] | ⚪ | Not verified by me: the warden hook blocked `dev/tests/rulings.test.sh` ("unknown command") and I did not work around it, so the four pytest cases and the exit status are unconfirmed here. By reading the old text, all three text checks would fail against it. VERIFY: run `dev/tests/rulings.test.sh` | dev/tests/rulings.test.sh | 1 | ALICE |
| R10 | [1/3] | ⚪ | The unmarked-async case checks only "collected 1 item" and the absence of "1 passed". A skip, or pytest-asyncio not loading, would also pass, so the skill's claim that pytest 8.4+ fails the test with that message has no check. This matches the PRD wording but falls short of AGENTS.md invariant 1. | dev/tests/rulings.test.sh:46 | 1 | BLAKE |
| R11 | [1/3] | ⚪ | F4 The changelog omits the strict-mode condition. An unmarked async test runs in auto mode. | CHANGELOG.md:12 | 3 | BOB |
| R12 | [1/3] | ⚪ | F5 The aggregate diff does not establish that each skill change and its changelog entry share a commit. | CHANGELOG.md:10 | general | BOB |
| R13 | [1/3] | ⚪ | F6 If `fill(q)` rejects, the response promise remains unobserved and can reject during teardown. | skills/e2e-testing/SKILL.md:38 | 5 | BOB |

Consolidation note: `consolidate_findings.py` merged five rows whose citations matched only after line-suffix stripping (R1 with `rulings.test.sh:72`, R2 with `:76`, R3 with `:45`, R5 with `CHANGELOG.md:12`, R6 with `CHANGELOG.md:14`).

## Alice

Consensus lens, implementation-aware. Eight findings (one 🟡, seven ⚪), listed in the table above. Rubric: R2 fail (the probes do not bind to the ruling they check), every other rule pass.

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

## Blake

Blind lens, PRD-only. Seven findings (two 🟡, five ⚪). Every blind rubric rule passes; B16 and B17 pass vacuously (the PRD has no Phase 2 or Phase 3).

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

Blake's stated limit: he could not run `dev/tests/rulings.test.sh` (warden blocked it in his sandbox), so his B15 rested on reading plus the test-gate block. The orchestrator ran it directly this cycle: `bash dev/tests/rulings.test.sh` → `10 passed, 0 failed`. Alice's R9 finding records the same blocked run and is resolved by that same evidence.

## Bob

Doubt lens (D1-D5) plus de-slop, via codex. Six findings (three 🟡, three ⚪).

FIX:
- F1 — dev/tests/rulings.test.sh:45 — Check the expected pytest exit status and unsupported-async diagnostic. Reject assertion execution in strict mode.
- F2 — dev/tests/rulings.test.sh:72 — Capture the output and require the unknown-marker diagnostic naming `slowx` alongside the nonzero exit.
- F3 — dev/tests/rulings.test.sh:76 — Use `rg -F` for all three checks. Require exit 1 for the forbidden phrase so search errors fail the check.
- F4 — CHANGELOG.md:12 — Qualify the async behavior with `pytest-asyncio` strict mode.

VERIFY:
- F5 — Run `git log --format='%h %s' --name-only b2b5ae9..8fcaffd -- CHANGELOG.md skills/` and confirm each skill commit includes its corresponding changelog entry. **Run this cycle, exit 0:** each of the three skill commits (`dd247b2`, `6662e22`, `7f77ea7`) carries `CHANGELOG.md` alongside its skill files, so invariant 6 holds.

KNOWN:
- F6 — The PRD mandates this exact example. Handling both promises together requires a change to the prescribed text.

R1: fail
R2: fail
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: fail
R10: fail
R11: pass
R12: pass
R13: pass

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

Carl: failed (gemini via copilot backend, model `gemini-3.8-flash` not available; exit 1 on the first dispatch and on the one retry). No output file was produced and none was consolidated. The UI/design lens is absent this cycle; the diff is markdown rulings, a shell test and a CI step, with no UI surface, so the loss is low-impact. The failure was exit 1, not exit 4, so Carl is not latched as permanently unavailable for the batch.

Verdict: 13 findings
Tests: 65 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0; dev/tests/rulings.test.sh 10 passed; dev/tests/lint-skills.test.sh 21 passed; dev/tests/verify-compat-probes.test.sh 14 passed; dev/tests/verify-compat-table-crosscheck.test.sh 6 passed; dev/tests/hooks.test.sh 14 passed)
