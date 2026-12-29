# PRD 00023 v2 build checks

## Direct build evidence (2026-12-29)

Line 24 still matched v1 at 9567ff0. On PATH Bash 5.3.20 and /bin/bash 3.2.57, v1 returned 0 instead of 1 for both `! true` and `false && true`. The print-only replacement for deletion selected the inherited directory `docs/dev/tmp/tmpeqnwd459/caller storage` in all four cases. The sentinel survived. All scratch copies were discarded.

Before the edit, five text checks failed on v1. The final suite rejected v1 on six checks after the ownership check was added. The print-only replay failed these checks on both shells (PATH labels shown):

```text
FAIL: bash exits 1 for negation
FAIL: bash exits 1 for and-list
FAIL: bash leaves inherited storage alone for normal
```

Separate scratch runs removed the array warning, removed the local declaration, then inverted the ruling 2 head and endless-read expectations. Each produced one failure:

```text
FAIL: shell-patterns states the empty array trap
FAIL: the function sees its local value
FAIL: under pipefail a pipe into head exits 141
FAIL: the read remedy stops on endless output
```

The first uncommitted draft had 28 lines. With `nope` exported and an inherited directory, ShellCheck and the release gate exited 0. Both shells preserved the sentinel and printed the owned path once. The Bash 3.2 control ran. Rulings: 137 passed, 0 failed, 0 skipped. Hooks: 19 passed. Compatibility: 43 assertions on each of five interpreters, 0 failures.

## Secondary verification (2026-12-29)

The coordinator confirmed that line 24 at 9feb4a8 matched 9567ff0. It put `finished=1` last and deleted `"$tmp_dir"` in the EXIT trap. I replaced only the deletion with `printf` in a scratch script. PATH Bash 5.3.20 and /bin/bash 3.2.57 each returned 0 instead of 1 for both `! true` and `false && true`. All four runs printed the inherited directory `docs/dev/tmp/tmp2r4q431p/caller storage`. Its `sentinel` file stayed intact. I confirmed the scratch directory was gone after the replay.

## Pre-commit checks (2026-12-29)

Pat flagged the missing revision of the first draft. The direct build record now identifies that draft as uncommitted. The checks below apply to the revised working files (skill blob `c9e8d53`, test blob `452f868`, changelog blob `eff6b8f`).

On both shells, failed cleanup under `set -e` masked exit 3. The revised trap preserves 3 and reports 1 if cleanup alone fails. It runs only after successful creation. Eight contradictory versions of the advice passed the fragment checks. The new whole-ruling check rejected each version in a separate scratch run. The test scanner recognized zero Bash functions, so the coordinator also checked the assertions by hand.

Before the revision, the strengthened runner failed three checks on v1 and one on the first draft. After the revision, the release checks ran with `nope=exported` and `finished=1`. All 163 ruling checks and 19 hook checks passed with no skips. All 43 compatibility assertions passed on each of five interpreters. ShellCheck and the four other CI scripts passed (126, 136, 22 and 6 checks). This was a working-tree run. Autopilot still requires verification at the completed build revision.

Separate scratch runs installed the trap too early, dropped the cleanup guard, let the completion flag come from the caller and removed only the local keyword. Each failed as expected. Examples from the system shell follow.

```text
FAIL: /bin/bash skips cleanup when mktemp fails
FAIL: /bin/bash exits 3 for script status 3 and cleanup status 7
FAIL: /bin/bash exits 1 for script status 0 and cleanup status 7
FAIL: /bin/bash rejects an unbound variable
FAIL: that trap finds the local unbound
```

## Task 2 review at 5af127e

The narrow run passed all 163 checks with no skips. The cleanup pass found no unused changes. Pat (Kiro, Claude Sonnet 5.6, high, session `sess_ddbee549-325f-472d-b8d4-2c407e8321be`) returned seven LOW findings. The task review procedure sends LOW findings to the task record.

- Two wording issues concern the same instruction. The skill names a line number and has two occurrences of `rc=$?`. Identify the temporary directory rule by its command and specify the capture inside the trap.
- One coverage gap reproduced. Removing the completion guard only from the combined print-only fixture still passed all 163 checks. Its successful creation cases always set the flag before exit. The status-only fixture does test an unfinished script. Check the combined case with the flag clear during fixture verification.
- Four suggestions concern test labels, duplicate checks, positional arguments and comment placement. The sentinel and stdout checks together cover inherited storage. The separate text checks diagnose specific failures. The section comment explicitly limits its two-shell claim to EXIT advice. No change for these four.

## Task 3 fixture checks at c340a73

Only line 24 of the skill changed since 9feb4a8. Each run used a fresh copy of the runner and skills, with print-only cleanup in the combined trap. PATH Bash 5.3.20 and /bin/bash 3.2.57 ran with `nope=exported` and `finished=1`. The final unmodified control exited 0 with 163 passed, 0 failed, 0 skipped. All 11 scratch directories were gone after the runs.

Nine mutations exited 1. One failure per run follows in order for the missing array warning, missing local declaration, missing `local` keyword, early trap, missing status-only reset, reversed ownership rule, missing cleanup guard and inverted head and endless-read checks.

```text
FAIL: shell-patterns states the empty array trap
FAIL: the function sees its local value
FAIL: that trap finds the local unbound
FAIL: /bin/bash skips cleanup when mktemp fails
FAIL: /bin/bash rejects an unbound variable
FAIL: shell-patterns preserves exit status and limits cleanup to owned storage
FAIL: /bin/bash exits 3 for script status 3 and cleanup status 7
FAIL: under pipefail a pipe into head exits 141
FAIL: the read remedy stops on endless output
```

Removing only the completion check from the combined trap still passed all 163 checks with no skips. Pat's correction task needs an unfinished case after successful creation.

The coordinator confirmed the prior inversion records were unchanged (v1 review 1, lines 76-81 and triage 00031, line 19). All eight contradictory bullet continuations from Devon passed 163 checks before c340a73. Each now fails the ownership check shown above.

## Task 4 corrections at a2d8d4c

Pat reviewed tasks 3 and 4 through Kiro with Claude Sonnet 5.6 at high effort. The coordinator discarded the first task 3 run because Kiro served medium effort. The dispatch ledger records both attempts. Task 3 confirmed the combined guard gap from task 2. Pat also found that a blank line could hide a second paragraph in the same bullet. Adding that paragraph at 402d361 still passed all 163 checks.

Task 4 identifies the temporary directory rule by command and specifies the status capture inside the trap. The revised test failed on the previous wording (170 passed, 1 failed, 0 skipped). In separate scratch runs with the revised wording, removing only the combined completion check failed on both shells. Adding a contradictory paragraph after a blank line failed the text check.

```text
FAIL: bash exits 1 for script status unfinished and cleanup status 0
FAIL: /bin/bash exits 1 for script status unfinished and cleanup status 0
FAIL: shell-patterns preserves exit status and limits cleanup to owned storage
```

With `nope=exported` and `finished=1`, the committed runner passed 171 checks with zero failures and skips. ShellCheck passed. Only skill line 24 changed since 9feb4a8. The Python and web probes, README and historical evidence are unchanged. Pat's task 4 note led to a changelog clarification. The creation order applies only to scripts that use temporary storage.
