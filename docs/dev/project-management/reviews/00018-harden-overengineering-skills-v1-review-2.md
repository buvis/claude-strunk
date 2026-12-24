---
prd: docs/dev/project-management/prds/wip/00018-harden-overengineering-skills-v1.md
review: 2
date: 2026-12-24
head_sha: d4f1c72f597ddb58fbd2580fbc6a1e65d01a3040
codex_thread_id: 01a2a84c-ee4b-7d71-9e37-f555e1a32fa6
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: 1cea36f2
  carl: fbdb2314
  carl_retry: 6ffebbcf
---

# Review: 00018-harden-overengineering-skills-v1 (cycle 2)

Diff range: `34b10d5fc6363da3c25ff80278c89020494a542c..d4f1c72f597ddb58fbd2580fbc6a1e65d01a3040`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 5 completed tasks (incremental review of the cycle 1 rework, cycle 2)
PRDs checked: 00018-harden-overengineering-skills-v1

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens, legacy engine)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop, resumed cycle 1 thread `01a2a84c-ee4b-7d71-9e37-f555e1a32fa6`)
- Carl: ❌ Failed (gemini via copilot backend: `Model "gemini-3.8-flash" is not available.`, exit 1 on the first dispatch and on the one retry; runtime failure, not exit 4, so not latched for the batch)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

Mechanical checks: no tautological test shapes (0 python test functions in the diff); fail-first replay skipped (this project has no pytest suite, so no `--replay-cmd` was passed). No carry-forward checks: cycle 1 queued none.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [2/3] | 🟠 | Rework regression: the new sentence "A comment-prefixed hit is always real debt" is false. The stated scan hits `dev/bin/release-checks:2` (`# Pre-release checks for strunk: the manifests parse...`), an ordinary header comment, and also the quoted marker examples in this repo's design and review docs. A model following the skill would put them in the ledger. Fix: treat every hit as a candidate, and drop prose and quoted examples whether or not a comment prefix comes first. | skills/harvest-debt/SKILL.md:24 | 5 | ALICE, BLAKE |
| R2 | [1/3] | 🟠 | A marker on a docstring's opening line (`"""strunk: ...`, `r"""strunk: ...`) is not matched (probed with `rg`), but the skill says the line-start branch "catches a marker opening an indented docstring". This ruling is false for the most common docstring form. The fixture at `dev/tests/hooks.test.sh:85` has no quotes, so it cannot detect this. | skills/harvest-debt/SKILL.md:23 | T2 | BLAKE |
| R3 | [1/3] | 🟡 | The new text says the line-start branch "catches a marker opening an indented docstring", but `    """strunk: naive scan, index when slow"""` does not match (probed; a bare indented `strunk: ` line does). The earlier discard of the docstring-opener gap does not cover this, because the skill now asserts the opposite of the tool's behavior. Fix: say "a marker that starts a line inside a docstring", and say that one on the same line as the opening quotes is missed. | skills/harvest-debt/SKILL.md:23 | 5 | ALICE |
| R4 | [1/3] | 🟡 | Regression: the old pattern found `# strunk:note` and a `# strunk:` whose note wraps to the next line; the required trailing space now drops both, including legacy `ponytail:` debt. The space is only needed to keep bare YAML keys out of the line-start branch, so the comment-prefix branch does not need it. The skill documents the loss instead of avoiding it. | skills/harvest-debt/SKILL.md:17 | T2 | BLAKE |
| R5 | [1/3] | 🟡 | Cycle 1 R1 now filters line-start prose, but the new claim that comment-prefixed hits are always debt is false. The example in `docs/dev/project-management/reviews/00018-harden-overengineering-skills-v1-review-1.md:48` matches the pattern. Replace both unconditional ledger rules with one instruction to retain only genuine shortcut notes in comments or docstrings. | skills/harvest-debt/SKILL.md:24 | 5 | BOB |
| R6 | [1/3] | 🟡 | The fixtures test scan matches only. Add a ledger acceptance case containing a YAML value, a quoted marker example and a genuine docstring marker. Require exactly one ledger row for the genuine marker. | dev/tests/hooks.test.sh:89 | 5 | BOB |
| R7 | [1/3] | ⚪ | The example of a line-start hit to drop, "a bare YAML key", can never be a hit: the pattern needs colon-space, and the `h.yml` assertion proves a bare `strunk:` is excluded. The case meant is a key with a value (`strunk: true`). The same wording is in the changelog (CHANGELOG.md:24). | skills/harvest-debt/SKILL.md:27 | 5 | ALICE |
| R8 | [1/3] | ⚪ | "Say so when that happens" cannot be followed: a compact or wrapped marker is not in the scan output, so the model never sees that it happened. Fix: state the limit in the final report, or give a second search for `(strunk\|ponytail):` with no space after it. | skills/harvest-debt/SKILL.md:32 | 5 | ALICE |
| R9 | [1/3] | ⚪ | The new ruling that a compact marker (`strunk:shortcut`) is missed has no probe in its commit (2ca1a2d changes only the skill and CHANGELOG), against AGENTS.md invariant 1. Fix: add one "not found" fixture for it to the harvest block. | dev/tests/hooks.test.sh:85 | 5 | ALICE |
| R10 | [1/3] | ⚪ | The PRD did not ask for the new judgement rule that drops line-start hits, and it can remove the docstring markers this work was meant to catch. Its "bare YAML key" example is also off, because `strunk:` with nothing after the colon never matches. | skills/harvest-debt/SKILL.md:25 | T2 | BLAKE |
| R11 | [1/3] | ⚪ | Dispatch `8c1a2a99` records both failure and success despite the review reporting Carl failed. Correcting duplicate terminal events belongs to the Autopilot dispatcher, outside this PRD. | docs/dev/project-management/autopilot/dispatch-metrics.jsonl:119 | general | BOB |

Gate note (decision gate, cycle 2): R1 and R5 are one defect (the false "comment-prefixed hit is always real debt" ruling at `skills/harvest-debt/SKILL.md:24`), raised by all three reviewers; R2 and R3 are one defect (the false "catches a marker opening an indented docstring" ruling at `skills/harvest-debt/SKILL.md:23`), raised by two. Both carry 🟠 after the merge, so the cycle does not converge.

### Auto-dismissed (ledger)

- [BLAKE] 🟡 A marker on a block-comment continuation line (` * strunk: ...`, JSDoc/C/Java style) is not matched (probed). This misses requirement (b), a marker after other text inside a `/*` comment, and the skill does not name the gap. | File: skills/harvest-debt/SKILL.md:17 — single-voice
- [BLAKE] ⚪ The tool fact "skips gitignored paths only inside a git repository" has no probe and no "facts checked" date (AGENTS.md invariant 1). | File: skills/harvest-debt/SKILL.md:13 — single-voice
- [BLAKE] ⚪ PRD gap: the README credits ponytail, but `LICENSE` carries only the buvis copyright. MIT requires the original copyright and permission notice in copies of substantial portions. The PRD defers only the check of the copyright line to the release hand-off. | File: LICENSE:3 — single-voice

## Alice

Consensus lens, implementation-aware. Findings: R1 (🟠), R3 (🟡), R7, R8, R9 (⚪).

```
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
```

Alice's note: both cycle-1 queued findings are resolved — the line-start prose and YAML filtering is stated, and the colon-space limit is in the skill and the CHANGELOG. She did not re-raise the discarded ones, did not re-run the suite, and probed the scan pattern with `rg` only.

## Blake

Blind lens, PRD-only. Findings: R1 (🟠, prose half), R2 (🟠), R4 (🟡), R10 (⚪), plus three re-raises auto-dismissed from the ledger.

```
B1: fail
B2: pass
B3: fail
B4: pass
B5: pass
B6: fail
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

Blake's note: warden blocked his narrow run of `dev/tests/hooks.test.sh` ("unknown command"); he did not work around it and relied on the test gate (17 passed). Pattern results come from direct `rg` probes. Every other required text (both Boundaries sentences, the smoke-test sentence, the removed mode lines and port history, `git blame`, the data sentence, Credits, CHANGELOG) is present.

## Bob

Doubt lens (D1-D5) + de-slop, via codex (resumed cycle 1 thread).

FIX: R5, R6 (both 🟡 as raised by Bob).
VERIFY: (none).
KNOWN: R11 (⚪) — a duplicate terminal dispatch event belongs to the autopilot dispatcher, outside this PRD.

```
R1: fail
R2: pass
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
```

```
D1: pass
D2: pass
D3: pass
D4: pass
D5: pass
```

## Carl

Carl: unavailable (gemini backend model `gemini-3.8-flash` not available via copilot; exit 1 on the first dispatch and on the single retry). No UI/design lens this cycle; the diff is documentation and shell-test only, so no frontend surface went unreviewed.

Verdict: 11 findings
Tests: 76 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 14 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures; dev/tests/hooks.test.sh 17 passed, lint-skills.test.sh 21 passed, rulings.test.sh 18 passed, verify-compat-probes.test.sh 14 passed, verify-compat-table-crosscheck.test.sh 6 passed)
