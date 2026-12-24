---
prd: docs/dev/project-management/prds/wip/00020-add-catalog-check-v1.md
review: 1
date: 2026-12-24
head_sha: c716a5e755d4a37d6c2ebf6ba71cbec40446db6e
codex_thread_id: 01a2a89b-23ae-7b72-a52e-a38e140483cc
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: 474d75b8
  carl: dbba597d
  carl_retry: 385b0000
---

# Review: 00020-add-catalog-check-v1

Diff range: `7b08f7dd61bd623604c189a0b246d86006dd2635..c716a5e755d4a37d6c2ebf6ba71cbec40446db6e`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 3 completed tasks (full review, cycle 1)
PRDs checked: 00020-add-catalog-check-v1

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
| R1 | [2/3] | ⚪ | A README row with an unclosed double quote passes rule 2 silently: the phrase after the last unpaired quote is never compared, and a quote missing earlier in the row shifts the pairs. Report a violation when `row.count('"') % 2` is non-zero, and add a fixture. | dev/bin/check-catalog:75 | 1 | ALICE, BOB |
| R2 | [2/3] | ⚪ | Only tokens that contain the literal `${CLAUDE_PLUGIN_ROOT}` are checked. A missing script written as `$CLAUDE_PLUGIN_ROOT/...` or as a relative path passes silently | dev/bin/check-catalog:162 | 1 | BLAKE, BOB |
| R3 | [1/3] | 🟡 | A skill whose frontmatter `description` is YAML-quoted fails the gate ("quoted description is not supported"), even when every README phrase is in it. Rule 2 asks only that the phrases occur. `lint-skills` accepts and unquotes this form (dev/bin/lint-skills:94), and YAML needs quotes for a description that contains ": ". Unquote the value instead of rejecting it; the test at dev/tests/check-catalog.test.sh:290 asserts the rejection and must change too | dev/bin/check-catalog:72 | 1 | BLAKE |
| R4 | [1/3] | 🟡 | The substring check accepts `postminimalism`, although the PRD requires the word `minimalism`. Use a case-sensitive word-boundary match and add a regression fixture. | dev/bin/check-catalog:117 | 1 | BOB |
| R5 | [1/3] | 🟡 | A malformed hook suppresses missing-script violations from valid sibling hooks. Validate each entry independently and test a missing script alongside an entry without `command`. | dev/bin/check-catalog:134 | 1 | BOB |
| R6 | [1/3] | 🟡 | A missing `skills/` directory and an empty README table produce a successful zero-skill summary. Report the missing directory explicitly and add a fixture. | dev/bin/check-catalog:27 | 1 | BOB |
| R7 | [1/3] | 🟡 | YAML block indicators such as `description: >` pass as descriptions when the README row has no phrases. Reject block scalar indicators and test both folded and literal descriptions. | dev/bin/check-catalog:63 | 1 | BOB |
| R8 | [1/3] | 🟡 | Python's JSON decoder accepts `NaN` and `Infinity` in otherwise valid objects. Reject nonstandard constants through `parse_constant` and add a malformed JSON fixture. | dev/bin/check-catalog:122 | 1 | BOB |
| R9 | [1/3] | 🟡 | Deeply nested JSON can raise `RecursionError` outside the exception handler. Catch it and test that the checker reports the affected file without a traceback. | dev/bin/check-catalog:180 | 1 | BOB |
| R10 | [1/3] | 🟡 | `assert_rejects` launches the checker three times and accepts diagnostics written exclusively to stderr. Capture one invocation, check its exit status and stdout separately, and inspect both streams for tracebacks. | dev/tests/check-catalog.test.sh:88 | 1 | BOB |
| R11 | [1/3] | 🟡 | The checker scans the skill directories twice on success. Collect the names once and reuse them for row validation and the summary. | dev/bin/check-catalog:185 | 1 | BOB |
| R12 | [1/3] | 🟡 | The assumption ledger replaces PRD 00007's recorded decisions with PRD 00020's assumptions. Restore the earlier section and append the new section. | docs/dev/project-management/meta/assumptions.md:3 | general | BOB |
| R13 | [1/3] | ⚪ | The non-string hook command guard has no fixture: every `command` in the test file is a string. Without the guard, `shlex.split` on a number gives a traceback, which the contract forbids, and no test would catch that. Add a `"command": 5` case. | dev/bin/check-catalog:145 | 1 | ALICE |
| R14 | [1/3] | ⚪ | Unrequested style drift on an existing line: the space before `>` was removed (`'{"plugins": ['>"$scratch/...`). Restore the single-space form `[' >"$scratch/...`. | dev/tests/lint-skills.test.sh:277 | 3 | ALICE |
| R15 | [1/3] | ⚪ | Any hook entry without a string `command` (for example a `prompt`-type hook) fails the check as a wrong-shape hooks.json. Rule 4 asks only that the file parses and that script paths in commands exist | dev/bin/check-catalog:139 | 1 | BLAKE |
| R16 | [1/3] | ⚪ | The missing-`python3` startup behavior remains untested. Start Claude Code with the plugin enabled and `python3` absent from PATH. Confirm the hook error appears and the doctrine is absent. | README.md:30 | 2 | BOB |

Consolidation note: `consolidate_findings.py` gave 18 rows. The orchestrator then merged two pairs that name one defect at one line but that the script kept apart: Alice's and Bob's unclosed-quote rows (R1), and Blake's and Bob's `${CLAUDE_PLUGIN_ROOT}` rows (R2). The script folded Blake's second finding (a multi-line plain description is read only up to its first line) into R3.

## Evidence run by the orchestrator

All on scratch copies of the repo (`docs/dev/tmp/evidence_00020.py`); no real file was changed. The control copy passed.

- R1 is confirmed. An unclosed `"bogus phrase` in the `python-testing` row gave exit 0.
- R4 is confirmed. `postminimalism` gave exit 0. The design specifies a substring match.
- R5 is confirmed in part: the run still exits 1 with a shape message, so the gate fails; only the second message is missing.
- R6 is confirmed for the script alone: no `skills/` and no rows gave exit 0 with "0 skills".
- R8 is confirmed: `NaN` gave exit 0.
- R9 is confirmed: 200000 nested arrays gave exit 1 with a `RecursionError` traceback.
- R12 is refuted. The assumption ledger is per plan by rule (autopilot `work/references/attempt-logging.md`, section "Assumption ledger"): the first task of a new plan replaces the file. Git history keeps the old text.
- R13: a numeric `command` gave exit 1 and the shape message, so the guard works; it only lacks a fixture.

## Alice

Consensus lens, implementation-aware. Findings: R1, R13, R14 (⚪).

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

Blind lens, PRD-only. Findings: R3 (🟡), R2, R15 (⚪), and the multi-line description note folded into R3 (⚪).

```
B1: pass
B2: pass
B3: pass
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

Alice's and Blake's stated limit: warden refused the test scripts in their sessions, so they checked them by reading. The orchestrator ran all of them (see Tests).

## Bob

Doubt lens (D1-D5) plus de-slop, via codex.

FIX: R4 to R12 (🟡).
VERIFY: R16 (⚪). Not queued: it names no exact project command (it needs an interactive Claude Code start).
KNOWN: R1, R2 (⚪); Bob rated both as outside the approved design.

```
R1: fail
R2: pass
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

Verdict: 16 findings
Tests: 234 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 14 skills 0 violations, check-catalog 14 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures, hooks.test.sh 19 passed, rulings.test.sh 18 passed; run separately: check-catalog.test.sh 135 passed, lint-skills.test.sh 42 passed, verify-compat-probes.test.sh 14 passed, verify-compat-table-crosscheck.test.sh 6 passed)
