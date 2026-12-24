---
prd: docs/dev/project-management/prds/wip/00023-add-shell-patterns-skill-v1.md
review: 2
date: 2026-12-24
head_sha: 90d6173c95ef0f30199c6d1cad35c312fd64546a
codex_thread_id: 01a2a8dd-c52c-7902-8b95-77f1ba896ed1
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: failed
dispatch_rows:
  bob: 564b8780
  carl: 1032bb1d
  carl_retry: c1590bce
---

# Review: 00023-add-shell-patterns-skill-v1

Diff range: `d6a235f02aa208aab0bfb182af6dcabdde48de89..90d6173c95ef0f30199c6d1cad35c312fd64546a`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 5 completed tasks (incremental review of rework tasks 2-5, cycle 2 of 2)
PRDs checked: 00023-add-shell-patterns-skill-v1

### Agent Status

- Alice: ✅ Available (Claude subagent, consensus lens, legacy engine)
- Blake: ✅ Available (Claude subagent, blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop, resumed thread)
- Carl: ❌ Failed (gemini via copilot backend: `Model "gemini-3.8-flash" is not available.`, exit 1 on the first dispatch and on the one retry; runtime failure, not exit 4, so not latched for the batch)
- Eve: ⏸️ Disabled: doubt reviewer is codex; codex rung guard not fired

Mechanical checks: no tautological test shapes; fail-first replay skipped (no pytest suite, so no `--replay-cmd`). No carry-forward checks (cycle 1 queued none).

Prior cycle: Alice confirms that rows 2 to 6 of cycle 1 (`read` text, line list, trap fixture, bash 3.2 exit trap, sort probe) are resolved in the code. The fix for the bash 3.2 exit trap brought in the two new HIGH rows R1 and R2 below.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [1/3] | 🟠 | Wrong ruling. `finished=1` as the last line replaces the script's exit status with 0 when the last command fails without tripping `set -e` (a negated command, or a failing left side of an and-list). `set -euo pipefail; ! true` exits 1, and the same with `finished=1` appended exits 0. The trap then sees a set flag and rc=0, so it keeps 0. No probe covers this case: the `eval "$body"` cases use only `echo $nope`, `:` and `exit 3` | skills/shell-patterns/SKILL.md:24 | 3 | BLAKE |
| R2 | [1/3] | 🟠 | The new completion-flag example instructs every Bash 3.2 script to delete `$tmp_dir`. A script without temporary storage can inherit that variable and delete an unrelated directory. Remove cleanup from the generic example or explicitly require successful `mktemp -d` assignment before installing it. | skills/shell-patterns/SKILL.md:24 | 3 | BOB |
| R3 | [1/3] | 🟠 | The replacement locale assertion can now fail, but the sixth required failure line remains outstanding. On a host with the en_US UTF-8 locale, invert the comparison at line 231, run `dev/tests/rulings.test.sh`, record the ruling 7 FAIL line, restore the comparison and rerun the gate. | dev/tests/rulings.test.sh:231 | 4 | BOB |
| R4 | [1/3] | 🟡 | The new ruling 5 probes for bash 3.2 sit inside the `version 3.` block, but the else branch records skips only for rulings 8 and 9. On a bash 4+ /bin/bash (the ubuntu CI) they do not run, and neither the output nor the skip count says so. Add `skip_test "no bash 3.2 (ruling 5 exit trap)"` to the else branch | dev/tests/rulings.test.sh:274 | 3 | ALICE |
| R5 | [1/3] | 🟡 | The text check for the empty-array trap cannot fail. `rg -F "bash 3.2 under"` also matches "On bash 3.2 under `set -eu`" on SKILL.md:24, so it still passes if the empty-array sentence on SKILL.md:27 is deleted | dev/tests/rulings.test.sh:312 | 3 | BLAKE |
| R6 | [1/3] | 🟡 | Both unbound-variable probes assume `nope` is absent from the caller's environment. An exported `nope` invalidates both tests. Add `unset nope` inside each child before exercising the failure. | dev/tests/rulings.test.sh:258 | 3 | BOB |
| R7 | [1/3] | 🟡 | The read fixture deliberately word-splits `$cmd`, breaking ruling 9 in new probe code. Pass commands as positional arguments to `bash -c` and invoke `"$@"` inside the process substitution. | dev/tests/rulings.test.sh:148 | 3 | BOB |
| R8 | [1/3] | 🟡 | The endless-output probe has no timeout. A regression that drains the stream would hang the release gate. Bound the child execution with the existing Python subprocess timeout pattern. | dev/tests/rulings.test.sh:150 | 3 | BOB |
| R9 | [1/3] | 🟡 | Removing `local local_dir=inside` leaves all three trap checks green. Record and assert the local value inside `set_trap` before testing its disappearance after return. | dev/tests/rulings.test.sh:199 | 2 | BOB |
| R10 | [1/3] | 🟡 | The completion fixture uses `eval` and parses combined status-command strings for three fixed cases. Pass a case name as an argument and dispatch with `case`, retaining all three expected statuses. | dev/tests/rulings.test.sh:266 | 3 | BOB |
| R11 | [1/3] | 🟡 | The rollback instruction restores the confirmed unsafe deletion. Replace the blanket revert instruction with a rollback that preserves the print-only trap, as the same document's review log recommends. | docs/dev/project-management/designs/00023-add-shell-patterns-skill-v1-rework-1-design.md:67 | 2 | BOB |
| R12 | [1/3] | 🟡 | The rework record confirms the trap regression proof remains outstanding. Temporarily remove `unset local_dir` from the print-only fixture, run `dev/tests/rulings.test.sh`, confirm all three trap checks fail, restore the line and rerun the suite. | docs/dev/project-management/meta/assumptions.md:17 | 2 | BOB |
| R13 | [1/3] | ⚪ | The exit trap bullet sets `finished=1` "as its last line (and before an early `exit 0`)". A script that ends in `exit 0`, or in `exit "$status"` with status 0, never reaches a last-line flag, so it exits 1. Say: set it before each `exit` that can return 0, and as the last line otherwise | skills/shell-patterns/SKILL.md:24 | 3 | ALICE |
| R14 | [1/3] | ⚪ | The PRD asks for each ruling with its reason in one clause, in a lead line, table and short lists. The pipefail, trap and grep bullets are multi-sentence paragraphs with several remedies each. The 60-line limit passes (28) only because the lines are very long | skills/shell-patterns/SKILL.md:23 | 1 | BLAKE |
| R15 | [1/3] | ⚪ | Dispatch `5f730c5c` has conflicting terminal records, first error and then success, although the review records Carl as failed. The metrics writer belongs to the external Autopilot workflow and falls outside this skill PRD. | docs/dev/project-management/autopilot/dispatch-metrics.jsonl:277 | general | BOB |

Consolidation note: `consolidate_findings.py` gave 13 rows and auto-dismissed 5 rows from Blake. Two of those dismissals were wrong: they matched settled entries for the same file, but the defects come from the cycle 1 rework, after those entries were settled. The orchestrator restored them as R1 and R5 and renumbered the table.

### Auto-dismissed (ledger)

- BLAKE 🟡: a ruling beyond the eleven, the bash 3.2 "finished" flag (skills/shell-patterns/SKILL.md:24). Settled entry: "No ruling beyond the eleven".
- BLAKE ⚪: ruling 3 departs from the PRD text (skills/shell-patterns/SKILL.md:25). Settled entry: ruling 3 differs from the spec.
- BLAKE ⚪: the repo scripts break the new rulings (dev/tests/rulings.test.sh:7). Settled entry: existing scripts break ruling 6; the line list is in `audit-results/shell-ruling-breaks-2026-12-24.md`.

## Evidence run by the orchestrator

- R1 is confirmed (`docs/dev/tmp/evidence_00023c2.py`), on `/bin/bash` 3.2 and on the PATH bash. The table shows the exit status of a script that ends in the command:

```
last command             no trap   simple EXIT trap   finished flag
! true                   1         1                  0
false && true            1         1                  0
[ -f /nope ] && echo x   1         1                  0
false                    1         1                  1
echo $nope (bash 3.2)    1         0                  1
```

  The flag repairs the unbound variable case, and it breaks the other three cases on each bash.
- R2 follows from reading: the trap text on line 24 holds `rm -rf -- "$tmp_dir"`, and the sentence does not make `mktemp -d` a condition. It was not run, because the run deletes a directory.
- R3 stays open. Warden refused Alice's and Blake's direct runs of `dev/tests/rulings.test.sh` in this cycle, so the inverted run was not done by another route. Supporting fact from Alice: `LC_ALL=en_US.UTF-8 sort` prints `a` then `B` on this host, and the new branch has no skip path when the locale exists, so an inverted expectation must fail. The FAIL line itself does not exist.
- R5 is confirmed: `rg -F "bash 3.2 under"` matches SKILL.md lines 24 and 27.

## Alice

Consensus lens, implementation-aware. Findings: R4 (🟡), R13 (⚪).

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

Blind lens, PRD-only. Findings: R1 (🟠), R5 (🟡), R14 (⚪), plus the three auto-dismissed rows.

```
B1: fail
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

## Bob

Doubt lens (D1-D5) plus de-slop, via codex.

FIX: R2 (🟠), R6, R7, R8, R9, R10, R11 (🟡).
VERIFY: R3 (🟠), R12 (🟡). Not queued: command shape (each needs an edit before the run).
KNOWN: R15 (⚪).

```
R1: fail
R2: fail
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

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

Carl: failed (gemini via copilot backend, model `gemini-3.8-flash` not available; exit 1 on the first dispatch and on the one retry). No output was produced and none was consolidated. The UI/design lens is absent this cycle; the diff has no UI surface.

Verdict: 15 findings
Tests: 107 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0: lint-skills 15 skills 0 violations, check-catalog 15 skills 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures, hooks.test.sh 19 passed, rulings.test.sh 88 passed)
