---
prd: docs/dev/project-management/prds/wip/00023-add-shell-patterns-skill-v1.md
review: 1
date: 2026-12-24
head_sha: d6a235f02aa208aab0bfb182af6dcabdde48de89
codex_thread_id: 01a2a8dd-c52c-7902-8b95-77f1ba896ed1
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: 9e325c36
  carl: 5f730c5c
  carl_retry: cc2c6da0
---

# Review: 00023-add-shell-patterns-skill-v1

Diff range: `99b22d840b431b72356974ed8e2549392f3e0142..d6a235f02aa208aab0bfb182af6dcabdde48de89`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 1 completed task (full review, cycle 1)
PRDs checked: 00023-add-shell-patterns-skill-v1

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
| R1 | [2/3] | 🟠 | PRD success criterion not met: the six probe inversions (rulings 2, 3, 4, 6, 7, 10) were never run, so there are no six failure lines. It is recorded as `unverified-criterion` | docs/dev/project-management/autopilot/deferred/202612241334-deferred.json:41 | 1 | ALICE, BOB |
| R2 | [2/3] | 🟡 | PRD ruling 2 says to read the first line with `read` or let the reader take the whole stream, but the skill never says to use `read`, only what is wrong with it. "For the first line of output that ends" is hard to parse and leaves endless producers with no advice. It also omits that `read` returns 1 on an unterminated last line. Say when to use `read` and how to handle its status | skills/shell-patterns/SKILL.md:23 | 1 | ALICE, BLAKE |
| R3 | [2/3] | ⚪ | The success criterion asks for each ruling break in `dev/bin` and `dev/tests` with its line. The deferred record gives only ruling numbers and file names and points to "the implementor report", and there is no durable copy of a line list. Put the lines in a tracked file | docs/dev/project-management/autopilot/deferred/202612241334-deferred.json:41 | 1 | ALICE, BOB |
| R4 | [1/3] | 🔴 | The EXIT trap can delete an unrelated directory when the caller exports `local_dir`. After the function returns, Bash restores the inherited value. Unset `local_dir` before calling `make_dir` and confine the fixture to the test directory | dev/tests/rulings.test.sh:190 | 1 | BOB |
| R5 | [1/3] | 🟠 | On stock macOS bash 3.2, a script that follows the skill (`set -euo pipefail` plus an EXIT trap) exits 0 on a `set -u` failure, including the empty-array case the skill warns about. The script stops early with "unbound variable" and returns 0, and `$?` inside the trap is also 0, so passing it through does not help. Add a clause to the trap or array ruling (for example a completion flag that the trap checks), with a 3.x-only probe | skills/shell-patterns/SKILL.md:16 | 1 | ALICE |
| R6 | [1/3] | 🟠 | The ruling 7 probe cannot fail on its main fact, that sort order depends on the locale. If the UTF-8 and C orders match, or the expected result at line 223 is inverted, the else branch calls skip_test and the script still exits 0. The spec requires a probe that fails if the fact is false, and one that fails when inverted. Line 216 only proves the C-locale order | dev/tests/rulings.test.sh:222 | 1 | BLAKE |
| R7 | [1/3] | 🟡 | Ruling 3 differs from the spec. The spec says to write the or-true form where no match is a valid result. The skill tells the reader to test for status 1, limits or-true to cases where every failure is harmless, and adds a separate `rc=0; grep -q ...` idiom. The change may be technically better, but it is not the specified ruling | skills/shell-patterns/SKILL.md:24 | 1 | BLAKE |
| R8 | [1/3] | 🟡 | The spec says "No ruling beyond the eleven", but the skill adds content: where `set -e` is off (line 14), "keep tmp_dir global" (line 16), the `grep -q` pipe trap (line 23), the `grep -q` rc idiom (line 24) and the empty-array guard (line 26) | skills/shell-patterns/SKILL.md:26 | 1 | BLAKE |
| R9 | [1/3] | 🟡 | A failed UTF-8 sort can count as a pass because empty output differs from the C sort. Capture the exit status before comparing the output | dev/tests/rulings.test.sh:223 | 1 | BOB |
| R10 | [1/3] | 🟡 | The Bash version check converts execution errors into compatibility skips. Check the command status explicitly and distinguish an unsupported version from a failed version query | dev/tests/rulings.test.sh:230 | 1 | BOB |
| R11 | [1/3] | 🟡 | The plain-function `set -e` probe accepts any failure that produces no output. Capture the child status and require exit 1 as well as empty output | dev/tests/rulings.test.sh:114 | 1 | BOB |
| R12 | [1/3] | 🟡 | The skill states that an empty read returns 1, but its probe accepts every nonzero status. Require exit 1 to test the stated fact | dev/tests/rulings.test.sh:140 | 1 | BOB |
| R13 | [1/3] | 🟡 | Three consecutive pipeline probes duplicate status capture and comparison. Extend `run_with_sigpipe` to accept the expected status and description, preserving the timeout and individual failure messages | dev/tests/rulings.test.sh:124 | 1 | BOB |
| R14 | [1/3] | ⚪ | PRD ruling 10 limits `printf '%s\n'` over `echo` to data that can start with a dash or hold a backslash. The table rule drops that limit, so a model may replace every `echo`, and the new probe code itself uses `echo` (dev/tests/rulings.test.sh:24). Put the qualifier back in the rule cell | skills/shell-patterns/SKILL.md:17 | 1 | ALICE |
| R15 | [1/3] | ⚪ | The spec asks for each reason in one clause and for short lists. The ruling 1, 3 and 5 reasons run to several clauses or sentences, and the ruling 3 bullet is a long paragraph with two code recipes | skills/shell-patterns/SKILL.md:24 | 1 | BLAKE |
| R16 | [1/3] | ⚪ | The spec asks for probes for rulings 2, 3, 4, 6, 7 and 10. The test also adds probes for rulings 1, 5 and 9, bash 4 controls and a placeholder check. On hosts without bash 3.2, the extra ruling 9 skip also raises the skipped count | dev/tests/rulings.test.sh:110 | 1 | BLAKE |
| R17 | [1/3] | ⚪ | Existing scripts break ruling 6 (a relative `cd` without an empty `CDPATH`): dev/tests/rulings.test.sh:7, dev/bin/release:7, dev/tests/hooks.test.sh:12, dev/tests/check-catalog.test.sh:7, dev/tests/lint-skills.test.sh:10, dev/tests/verify-compat-probes.test.sh:22, dev/tests/verify-compat-table-crosscheck.test.sh:9. The success criterion needs each one listed | dev/tests/rulings.test.sh:7 | general | BLAKE |
| R18 | [1/3] | ⚪ | Existing scripts break ruling 5: dev/bin/verify-compat:46 uses `mktemp` without `-d`, and dev/tests/verify-compat-probes.test.sh:234 makes a temporary directory with no EXIT trap. The success criterion needs both listed | dev/tests/verify-compat-probes.test.sh:234 | general | BLAKE |
| R19 | [1/3] | ⚪ | The private delivery hook does not name `shell-patterns`. The hook lives outside this repository and the PRD excludes its integration | docs/dev/project-management/designs/00023-add-shell-patterns-skill-v1-design.md:110 | general | BOB |
| R20 | [1/3] | ⚪ | Existing shell scripts break several rulings. The PRD explicitly requires reporting these violations and excludes repairs | docs/dev/project-management/autopilot/deferred/202612241334-deferred.json:41 | general | BOB |

Consolidation note: `consolidate_findings.py` gave 16 rows. The orchestrator then split four rows that the script had merged only because they cite the same file: Blake's ruling 3 row (R7) and one-clause row (R15) out of Alice's R5, Bob's `read` row (R12) out of R11, and Blake's ruling 6 row (R17) out of R16. R5 therefore has one reviewer, not two. Blake cites tasks by PRD phase; the table uses the one real task.

## Evidence run by the orchestrator

- R4 is confirmed. A copy of the fixture, with `rmdir` in place of the recursive delete and an exported `local_dir` that names an empty scratch directory, removed that directory and gave exit 0 (`docs/dev/tmp/evidence_00023_trap.py`).
- R5 is confirmed with `/bin/bash` (`docs/dev/tmp/evidence_00023_exit.py`). With any EXIT trap, an unbound variable or an empty array under `set -u` ends the script with exit 0; with no trap it gives exit 1. A trap that saves `$?` sees 0. A completion flag that the trap checks gives exit 1. An ordinary `false` still gives exit 1. The PATH bash gives exit 1 in each unbound-variable case.
- R1 is closed by a run in this session, except for ruling 7. One expectation of each of the six probes was inverted in place, `dev/tests/rulings.test.sh` was run (exit 1; 69 passed, 5 failed, 1 skipped), and the file was restored (`git status` shows it unchanged). The direct run that warden refused in the build session was allowed here. Lines:

```
ruling 2:  FAIL: under pipefail a pipe into head exits 141
ruling 3:  FAIL: grep -c exits 1 on no match
ruling 4:  FAIL: local v=$(false) leaves status 0
ruling 6:  FAIL: an inherited CDPATH captures a relative cd
ruling 7:  skipped: no en_US UTF-8 locale that changes the sort order (ruling 7)
ruling 10: FAIL: echo prints nothing for the data -n
```

- R6 is confirmed by the ruling 7 line above: the inverted probe is skipped, it does not fail.

## Alice

Consensus lens, implementation-aware. Findings: R5 (🟠), R1, R2 (🟡), R3, R14 (⚪).

```
R1: pass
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

Alice reported that one search printed two lines of Blake's output file, and that no finding or verdict uses them.

## Blake

Blind lens, PRD-only. Findings: R6 (🟠), R2, R7, R8 (🟡), R15, R16, R17, R18 (⚪). Warden refused Blake's runs of the test script and the two linters, so Blake relied on the test gate line and on reading the code.

```
B1: fail
B2: fail
B3: pass
B4: pass
B5: fail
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

## Bob

Doubt lens (D1-D5) plus de-slop, via codex.

FIX: R4 (🔴), R9, R10, R11, R12, R13 (🟡).
VERIFY: R1 (🟠; run in this session, see Evidence); R3 (⚪). R3 is not queued: it names no project command.
KNOWN: R19, R20 (⚪).

```
R1: fail
R2: fail
R3: fail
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

Verdict: 20 findings
Tests: 94 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 15 skills 0 violations, check-catalog 15 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures, hooks.test.sh 19 passed, rulings.test.sh 75 passed)
