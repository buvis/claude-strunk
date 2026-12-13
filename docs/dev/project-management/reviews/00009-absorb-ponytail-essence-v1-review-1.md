---
prd: docs/dev/project-management/prds/wip/00009-absorb-ponytail-essence-v1.md
review: 1
date: 2026-12-13
head_sha: 6f8e0d54d93c327087a296d1d203b80ccbf79a32
codex_thread_id: 01a26f50-dcae-7881-a8fa-905d4663c875
reviewers: alice,blake,bob,carl
agents:
  alice: available
  blake: available
  bob: available
  carl: available
dispatch_rows:
  bob: 949b7d6d
  carl: c18d85da
---

# Review: 00009-absorb-ponytail-essence-v1

Diff range: `ae864aa0e890f07f226fd06fb14867f8efef8a36..6f8e0d54d93c327087a296d1d203b80ccbf79a32`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 5 completed tasks (full review, cycle 1)
PRDs checked: 00009-absorb-ponytail-essence-v1

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop)
- Carl: ✅ Available (gemini via copilot backend, UI/design lens)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [2/4] | 🟡 | Redundant control flow in main(): the `except Exception: return 0` branch is followed by an identical `return 0`. Drop the explicit `return 0` in the except, or use `pass`, and keep the single trailing return. Behavior is unchanged. | hooks/inject_doctrine.py:18 | 2 | ALICE, CARL |
| R2 | [1/4] | 🟠 | The unquoted plugin root breaks SessionStart when the installation path contains spaces or glob characters. Quote the full script path in the hook command. | hooks/hooks.json:8 | 2 | BOB |
| R3 | [1/4] | 🟡 | New behaviors (STRUNK_NO_DOCTRINE kill-switch, fail-open when doctrine.txt is missing, the <=600-byte doctrine budget, the harvest-debt dual-marker rg pattern) are covered only by manual acceptance checks. The repo already has an automated test convention in dev/tests/*.test.sh (lint-skills.test.sh, verify-compat-probes.test.sh), so a small hooks test would catch regressions and could gate the budget. I ran the hook by hand: it prints the doctrine (497 bytes) and prints nothing under STRUNK_NO_DOCTRINE=1. | hooks/inject_doctrine.py:12 | 2 | ALICE |
| R4 | [1/4] | 🟡 | The fail-open handler misses errors when Python flushes buffered stdout during shutdown. A closed output pipe can turn the intended exit 0 into exit 120. Write the doctrine inside the handler without buffering. | hooks/inject_doctrine.py:17 | 2 | BOB |
| R5 | [1/4] | 🟡 | The harvest scan treats marker examples as debt. The tracked design document contains inline `# strunk:` and `# ponytail:` examples that match the regex. Treat search hits as candidates and report only actual source comments. | skills/harvest-debt/SKILL.md:19 | 4 | BOB |
| R6 | [1/4] | 🟡 | The harvest instructions require one row per search hit and one row per marker, but `rg -n` emits one row per matching line. The row template also omits the required marker tag. Specify one tagged row per actual marker, including when a line contains two. | skills/harvest-debt/SKILL.md:21 | 4 | BOB |
| R7 | [1/4] | 🟡 | The repo-wide harvest silently skips tracked hidden paths under ripgrep defaults. Include hidden paths while retaining ignore rules and explicitly excluding `.git`. | skills/harvest-debt/SKILL.md:19 | 4 | BOB |
| R8 | [1/4] | 🟡 | The diff ships no regression tests for the registered hook or dual-marker harvest. The design specifies manual acceptance checks, while the repository requires new behavior to ship with tests. Add a repeatable hook check and a harvest fixture that covers both markers and rejects examples. | N/A | general | BOB |
| R9 | [1/4] | 🟡 | The harvest instructions explain the old grep command and repeat the legacy-marker history. Keep the current scan, its exclusion rules, and the ledger instructions. | skills/harvest-debt/SKILL.md:13 | 4 | BOB |
| R10 | [1/4] | 🟡 | Executable hook and configuration lack automated regression tests in dev/tests/ | hooks/inject_doctrine.py:1 | 2 | CARL |
| R11 | [1/4] | 🟡 | Em dash in output template violates project writing standards | skills/harvest-debt/SKILL.md:30 | 4 | CARL |
| R12 | [1/4] | ⚪ | The new CHANGELOG entries are hard-wrapped over 4 lines each. The existing Added entries are single-line, and the project convention is one line per entry. This is style drift, not a defect. | CHANGELOG.md:14 | 5 | ALICE |
| R13 | [1/4] | ⚪ | The three skill descriptions are trigger-led ("Use when the user says ..."), not the design doc's wording. This is a deliberate fix for lint-skills (commit 9ab54d2). All three are under 250 chars and keep the required triggers. It is a spec deviation worth noting, not a defect. | skills/harvest-debt/SKILL.md:3 | 4 | ALICE |
| R14 | [1/4] | ⚪ | harvest-debt scan regex `(#\|//) ?(strunk\|ponytail):` only matches `#` and `//` comments. Markers in `/* */`, `<!-- -->`, `--` or `;` comments are silently missed, so debt in CSS, HTML, SQL or Lisp files never reaches the ledger. The PRD does not name the comment syntaxes, so this is not a spec violation. | skills/harvest-debt/SKILL.md:19 | 4 | BLAKE |
| R15 | [1/4] | ⚪ | The PRD risk section says "the fixture test pins it" for dual-marker matching, but no fixture or test file ships. The Phase 1 acceptance only requires the documented command to report both markers on a fixture. I confirmed the regex matches both markers, but nothing in the repo guards it against regression. | N/A | general | BLAKE |
| R16 | [1/4] | ⚪ | Minor additions beyond the PRD. harvest-debt adds an optional `git blame` owner column and an offer to write `STRUNK-DEBT.md`. The review and audit skills add "stop <skill>" / "normal mode" revert phrases (ponytail carry-overs), and audit-overengineering ends with a "-M deps" metric. All are harmless. | skills/harvest-debt/SKILL.md:34 | general | BLAKE |
| R17 | [1/4] | ⚪ | Missing trailing newline at end of hooks/doctrine.txt | hooks/doctrine.txt:1 | 1 | CARL |

Consolidation note: rows R1 and R4 cite adjacent lines in the same handler; the consolidator merged ALICE's and CARL's redundant-return rows after citation-suffix stripping, and kept BOB's buffered-flush row separate because it names a different defect.

## Alice

Implementation-aware consensus lens. Findings R1, R3, R12, R13 above.

Checks run: `wc -c hooks/doctrine.txt` = 497 (within the 600 limit); the doctrine text contains ladder, YAGNI, `strunk:`, trust, calibration and "runnable check"; `hooks/hooks.json` has a SessionStart entry matching the contract; README rows and the STRUNK_NO_DOCTRINE note present; CHANGELOG entries under `[Unreleased]` Added and mention "intensity levels".

Not run: `dev/bin/lint-skills` — warden blocked the invocation inside her sandbox, so she did not confirm the validator herself (the orchestrator's gate run did: 14 skills, 0 violations).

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

Blind lens, PRD-only prompt. Findings R14, R15, R16 above — all ⚪ Low.

Verified independently: doctrine 497 bytes and carries all six ladder rungs, YAGNI, delete-over-addition, the `strunk:` marker with ceiling and upgrade path, all six carve-outs and the runnable-check rule; `hooks/inject_doctrine.py` prints the doctrine and exits 0, exits 0 silently under `STRUNK_NO_DOCTRINE=1`, and fails open on a read error; `hooks/hooks.json` registers `python3 ${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py` under `.hooks.SessionStart`; all three skills exist, self-contained, descriptions ~170-190 chars; README.md:24-26 carry the three rows and README.md:30 names the kill-switch; CHANGELOG.md:14-21 sit in `[Unreleased]` Added; the diff touches only the 8 expected files and adds no dependencies.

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

Doubt lens (codex, static sandbox) plus de-slop. Findings R2, R4, R5, R6, R7, R8, R9 above.

FIX:
- Unquoted plugin path — hooks/hooks.json:8 — Quote the full expanded script path.
- Buffered output can fail after `main()` returns — hooks/inject_doctrine.py:17 — Use an unbuffered write inside the fail-open handler.
- Examples enter the debt ledger — skills/harvest-debt/SKILL.md:19 — Filter search candidates to actual source comments before reporting.
- Ledger can lose a marker or its type — skills/harvest-debt/SKILL.md:21 — Emit one row per marker and add the marker type to the row template.
- Tracked hidden paths are skipped — skills/harvest-debt/SKILL.md:19 — Search hidden paths, honor ignore rules, and exclude `.git`.
- Regression tests are absent from the diff — N/A — Add repeatable checks for hook registration, injection, opt-out, and missing doctrine, plus a dual-marker harvest fixture with a prose example.
- Scan instructions carry migration history — skills/harvest-debt/SKILL.md:13 — Remove the old command comparison and keep the current scan rules.

VERIFY:
- (none)

KNOWN:
- (none)

```
R1: fail
R2: pass
R3: pass
R4: fail
R6: pass
R7: pass
R8: fail
R9: fail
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

Gemini lens via the copilot backend. Findings R1 (with Alice), R10, R11, R17 above.

He ran `dev/bin/lint-skills`, `dev/bin/release-checks` and `dev/tests/lint-skills.test.sh` inside his own sandbox, plus a temp-dir fixture proving the harvest regex matches both `# strunk:` and `// ponytail:`. Two of his probes were refused for path permissions (`~/.claude`, a `find` over `~/git/src/github.com/buvis`); neither affected a finding.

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

Verdict: 17 findings
Tests: 27 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0; dev/tests/lint-skills.test.sh 13 passed; dev/tests/verify-compat-probes.test.sh 12 passed; dev/tests/verify-compat-table-crosscheck.test.sh 2 passed)
