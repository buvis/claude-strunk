---
prd: docs/dev/project-management/prds/wip/00018-harden-overengineering-skills-v1.md
review: 1
date: 2026-12-24
head_sha: 34b10d5fc6363da3c25ff80278c89020494a542c
codex_thread_id: 01a2a84c-ee4b-7d71-9e37-f555e1a32fa6
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: ca0d14d1
  carl: 8c1a2a99
---

# Review: 00018-harden-overengineering-skills-v1

Diff range: `c8ee5e1e2b08cde3a4fd44452fbfa0cedaf35a83..34b10d5fc6363da3c25ff80278c89020494a542c`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 4 completed tasks (full review, cycle 1)
PRDs checked: 00018-harden-overengineering-skills-v1

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens, legacy engine)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop)
- Carl: ❌ Failed (gemini via copilot backend: `Model "gemini-3.8-flash" is not available.`, exit 1 on both the first dispatch and the one retry; runtime failure, not exit 4, so not latched for the batch)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

Mechanical checks: no tautological test shapes (0 python test functions in the diff); fail-first replay skipped (this project has no pytest suite, so no `--replay-cmd` was passed).

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/3] | 🟠 | The skill still says the comment prefix keeps prose out of the ledger, but the new `^[ \t]*` branch needs no prefix. A YAML `strunk: true` or a wrapped prose line starting `ponytail: ` is now a hit, and a model following the text will treat it as real commented debt. The `h.yml` fixture only excludes the bare key. Fix: say a hit is either a marker after a comment prefix or the first text on its line, and that non-comment hits of the second kind are dropped. | skills/harvest-debt/SKILL.md:21 | 2 | ALICE, BLAKE, BOB |
| R2 | [2/3] | 🟡 | The new pattern requires a space after the colon, so `# strunk:` with its text wrapped to the next line, or `# strunk:shortcut`, was found before and is now silently missed. Neither the skill nor the CHANGELOG says so, and the design doc wrongly says the space was carried over from the old pattern. Fix: require the space only on the line-start branch, or state the limit in both places. | skills/harvest-debt/SKILL.md:17 | 2 | ALICE, BLAKE |
| R3 | [1/3] | 🟡 | Two new tool facts have no probe and the skill has no `facts checked` date, against AGENTS.md invariant 1: the scan skips gitignored paths only inside a git repository, and `git blame -L<line>,<line> -- <file>` works. Fix: add probes to dev/tests/rulings.test.sh. | skills/harvest-debt/SKILL.md:13 | 2 | ALICE |
| R4 | [1/3] | 🟡 | Requirement (b) is not met for multi-line block comments: in `/**` then ` * strunk: naive scan` then ` */`, the continuation line is not matched (probed). This is common JSDoc and Rust/CSS block style, no fixture covers it, and the PRD's proposed pattern has the same limit | skills/harvest-debt/SKILL.md:17 | T2 | BLAKE |
| R5 | [1/3] | 🟡 | A marker on the opening line of a docstring (`    """strunk: ...`) is not matched (probed), although the success criterion says a marker in a docstring line is in the ledger. The fixture labelled "docstring opener" has no quotes, so it only tests a bare indented line | dev/tests/hooks.test.sh:85 | T1 | BLAKE |
| R6 | [1/3] | 🟡 | The new fixtures cover space indentation and `#` comments only. Add a tab-indented legacy marker and markers following text in `//`, `/*` and `--` comments. | dev/tests/hooks.test.sh:85 | 1 | BOB |
| R7 | [1/3] | 🟡 | The bare YAML assertion passes against the old pattern. Pair it with a positive unindented marker in an exact match-set assertion so the test distinguishes the old and new behavior. | dev/tests/hooks.test.sh:95 | 1 | BOB |
| R8 | [1/3] | 🟡 | `\|\| true` discards scan errors. Partial output can satisfy the assertions despite a failed scan. Require exit status zero because the fixture contains mandatory matches. | dev/tests/hooks.test.sh:89 | 1 | BOB |
| R9 | [1/3] | 🟡 | The design repeats fixture and commit counts that contradict its detailed contracts. Replace the counts in the module table with references to contracts 1 and 8. | docs/dev/project-management/designs/00018-harden-overengineering-skills-v1-design.md:18 | general | BOB |
| R10 | [1/3] | 🟡 | The design incorrectly says the old pattern required a space after the colon. Replace the explanation with the actual compatibility tradeoff and record the narrowing in the changelog. | docs/dev/project-management/designs/00018-harden-overengineering-skills-v1-design.md:69 | 2 | BOB |
| R11 | [1/3] | ⚪ | A marker on a ` * strunk: ` continuation line of a `/* */` or JSDoc block is still not found, although it sits inside a `/*` comment (PRD requirement b). The old pattern missed it too. Fix: allow an optional `\*[ \t]+` in the line-start branch, or name this case as a limit in the skill. | skills/harvest-debt/SKILL.md:17 | 2 | ALICE |
| R12 | [1/3] | ⚪ | PRD gap: problem (4) names the licence file too, but the solution asks only for a README credit. LICENSE carries no ponytail copyright or permission notice, which MIT requires to travel with substantial portions; the roadmap's pre-release step (evolution-roadmap-2026-12-22.md:36) only compares the README credit | LICENSE:3 | T4 | BLAKE |
| R13 | [1/3] | ⚪ | Confirm each user-visible change carries its own changelog entry. Run `git log --reverse -p c8ee5e1..34b10d5 -- CHANGELOG.md README.md skills/ dev/tests/hooks.test.sh` and inspect each commit separately. (not queued: command shape — a git-log inspection is not a project verification command) | CHANGELOG.md:23 | general | BOB |
| R14 | [1/3] | ⚪ | Compact markers such as `# strunk:shortcut` no longer match. The design explicitly accepts this restriction from the proposed PRD pattern, so changing the syntax is outside this review cycle. | skills/harvest-debt/SKILL.md:17 | 2 | BOB |

Consolidation note: `consolidate_findings.py` merged row R1's citations after suffix stripping (`skills/harvest-debt/SKILL.md:21 ~ skills/harvest-debt/SKILL.md:19`).

## Alice

Consensus lens, implementation-aware. Findings: R1 (🟠), R2, R3 (🟡), R11 (⚪).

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

Verification note (Alice): she did not run `dev/tests/hooks.test.sh` (warden blocked it and she did not work around it); she relied on the staged Test gate line. `dev/bin/release-checks` passed under her own run. The shipped pattern finds all 10 markers in `/Users/bob/.claude/hooks`.

## Blake

Blind lens, PRD-only. Findings: R2, R4, R5 (🟡), R12 (⚪), plus the prose-leak half of R1.

```
B1: fail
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

Blake's note: `dev/bin/release-checks` passed (14 skills, 0 violations; 43 assertions x 5 interpreters, 0 failures). The shipped pattern finds 10 of 10 markers in `/Users/bob/.claude/hooks`. Warden blocked his direct run of `dev/tests/hooks.test.sh`, so he relied on the Test gate for its exit 0. B16 and B17 pass vacuously: the PRD has no Phase 2 or 3.

## Bob

Doubt lens (D1-D5) + de-slop, via codex.

FIX: R1, R6, R7, R8, R9, R10 (all 🟡 as raised by Bob).
VERIFY: R13 (⚪) — the changelog-per-commit check; not queued, see the row's note.
KNOWN: R14 (⚪) — compact markers such as `# strunk:shortcut` no longer match; the design accepts that restriction.

```
R1: fail
R2: fail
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

```
D1: pass
D2: pass
D3: pass
D4: pass
D5: pass
```

## Carl

Carl: unavailable (gemini backend model `gemini-3.8-flash` not available via copilot; exit 1 on the first dispatch and on the single retry). No UI/design lens this cycle; the diff is documentation and shell-test only, so no frontend surface went unreviewed.

Verdict: 14 findings
Tests: 76 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 14 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures; dev/tests/hooks.test.sh 17 passed, lint-skills.test.sh 21 passed, rulings.test.sh 18 passed, verify-compat-probes.test.sh 14 passed, verify-compat-table-crosscheck.test.sh 6 passed)
