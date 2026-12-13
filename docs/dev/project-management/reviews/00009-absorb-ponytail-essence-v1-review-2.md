---
prd: docs/dev/project-management/prds/wip/00009-absorb-ponytail-essence-v1.md
review: 2
date: 2026-12-13
head_sha: 7c27c8e9315ccbec78975c1d97fda52149cc5e83
codex_thread_id: 01a26f50-dcae-7881-a8fa-905d4663c875
reviewers: alice,blake,bob,carl
agents:
  alice: available
  blake: available
  bob: available
  carl: available
dispatch_rows:
  bob: 5d34cb12
  carl: 6fdea02b
---

# Review: 00009-absorb-ponytail-essence-v1

Diff range: `6f8e0d54d93c327087a296d1d203b80ccbf79a32..7c27c8e9315ccbec78975c1d97fda52149cc5e83`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 7 completed tasks (incremental review, cycle 2, rework since cycle 1)
PRDs checked: 00009-absorb-ponytail-essence-v1

The rework diff carries two code changes — `hooks/inject_doctrine.py:18`
(`except Exception: pass`, cycle-1 R1) and `hooks/hooks.json:8` (quoted plugin
root, cycle-1 R2) — plus autopilot telemetry and review-ledger bookkeeping
files. Both cycle-1 actionable findings are resolved; all four reviewers
confirmed or did not contest them.

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop, resumed thread `01a26f50`)
- Carl: ✅ Available (gemini via copilot backend, model gemini-3.8-flash, UI/design lens)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [1/4] | 🟡 | The Bob and Carl dispatch IDs each have two successful completion rows with different elapsed times. The dispatch ledger mirror repeats both pairs. Keep one authoritative completion per ID so counts and durations are unambiguous. | docs/dev/project-management/autopilot/dispatch-metrics.jsonl:74 | general | BOB |
| R2 | [1/4] | ⚪ | The hooks.json command wraps the plugin root in quotes (`python3 "${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py"`). It differs textually from the PRD string but is functionally equivalent and safer for paths with spaces | hooks/hooks.json:8 | 2 | BLAKE |
| R3 | [1/4] | ⚪ | I did not run `dev/bin/lint-skills` (the create-skill validator equivalent) because warden blocked it as an unknown command. "Validator green" is therefore unverified by me. Manual check: all three descriptions are well under 250 characters and have valid frontmatter | skills/review-overengineering/SKILL.md:3 | 3 | BLAKE |

### Auto-dismissed (ledger)

- [BLAKE] ⚪ harvest-debt's marker regex `(#|//) ?(strunk|ponytail):` only matches `#` and `//` comments. It misses `/* strunk: */`, `-- strunk:` (SQL/Lua) and `<!-- strunk: -->`. The spec says "comment markers" with no limit, so this is a narrow reading, though the fixture case (one `ponytail:`, one `strunk:`) is satisfied for `#` and `//` | File: skills/harvest-debt/SKILL.md:19 — single-voice; reporter confirms it is not a spec violation
- [BLAKE] ⚪ Small additions not in the PRD: an optional `git blame` owner-per-row hint, an offer to write the ledger to `STRUNK-DEBT.md`, and "stop X / normal mode" revert lines (the same lines are in audit-overengineering and review-overengineering). These are ponytail port carry-overs and are harmless, but they are mild scope creep | File: skills/harvest-debt/SKILL.md:34 — single-voice; reporter judges the additions harmless

Mechanical test checks: 0 test functions in 0 test files were scanned by
`detect_tautological_tests.py` (the rework diff changes no test file), so no
`[MECH]` line was absorbed. No prior-cycle verification-check queue exists for
this PRD, so nothing was carried forward.

## Alice

Implementation-aware consensus lens. No issues found.

Prior findings, checked against the current files:

- R1 (redundant `return 0` in the except branch) is resolved. `hooks/inject_doctrine.py:18` now reads `except Exception: pass`, and one trailing `return 0` at `hooks/inject_doctrine.py:20` remains. Behavior is unchanged: it still fails open and exits 0, and the kill-switch path at line 14 is untouched.
- R2 (unquoted plugin root) is resolved. `hooks/hooks.json:8` now has the command `python3 "${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py"`. The JSON escaping is valid. Claude Code substitutes `${CLAUDE_PLUGIN_ROOT}` textually in hooks.json, so the quoted form expands to a quoted path and survives spaces or glob characters in the install path.
- R8 (no regression tests) was not re-raised. It is a settled deferral recorded in the ledger.

Regression check: none found. Only those two lines changed in code, plus
autopilot metrics and review-ledger bookkeeping files. The `pass` in the except
branch matches the design's fail-open contract. She used the reported gate
results and did not rerun the suite.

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

## Blake

Blind lens, PRD-only prompt. Findings R2, R3 above, plus two rows the ledger
auto-dismissed — all ⚪ Low.

Verified independently: `hooks/doctrine.txt` is 497 bytes (limit 600) and opens
with a strunk attribution, carrying "ladder", "YAGNI", "strunk:", "trust",
"calibration", "runnable check", "accessibility", the six rungs and
delete-over-addition; `inject_doctrine.py` prints the doctrine and exits 0,
prints nothing and exits 0 under `STRUNK_NO_DOCTRINE=1`, and swallows a missing
`doctrine.txt` (prints nothing, exits 0); `hooks.json` has a `SessionStart`
entry; all three skills exist; README lines 24-26 carry the three rows and line
30 names the kill-switch; CHANGELOG `[Unreleased]` lines 14-21 name the hook,
the three skills and `STRUNK_NO_DOCTRINE=1`; no new dependencies, and the
skills are self-contained with no shared scripts.

Not run: `dev/bin/lint-skills` — warden blocked it inside his sandbox, which is
finding R3 above. The orchestrator's gate run covers it (14 skills, 0
violations).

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

## Bob

Doubt lens (codex, static sandbox, cycle-1 thread resumed) plus de-slop.
Finding R1 above.

FIX:
- Duplicate dispatch completions — docs/dev/project-management/autopilot/dispatch-metrics.jsonl:74 — Keep one authoritative completion per dispatch ID in both metrics files.

VERIFY:
- (none)

KNOWN:
- (none)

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

```
D1: pass
D2: pass
D3: pass
D4: pass
D5: pass
```

## Carl

Gemini lens via the copilot backend (model gemini-3.8-flash). No issues found.

He read the scoped diff and the review context, inspected
`hooks/inject_doctrine.py` and `hooks/hooks.json` directly, ran
`dev/bin/release-checks` and every `dev/tests/*.test.sh`, exercised
`inject_doctrine.py` with and without `STRUNK_NO_DOCTRINE=1`, and validated
`hooks.json` with `jq -e '.hooks.SessionStart'`.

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

Verdict: 3 findings
Tests: 27 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0; dev/tests/lint-skills.test.sh 13 passed; dev/tests/verify-compat-probes.test.sh 12 passed; dev/tests/verify-compat-table-crosscheck.test.sh 2 passed)
