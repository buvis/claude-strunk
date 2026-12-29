# Preserve the last Bash status and restrict cleanup to owned storage

## Architecture fit

The plugin supplies advice. The release gate runs the examples. The direct build predates this design review. Use the original skill at 9feb4a8 as the baseline and verify the existing patch against the contract before handing it to completion reviewers.

The WIP checkboxes record the direct build. Open three Autopilot tasks for independent baseline reproduction, validation and correction of the patch, then fixture mutations and final verification. Keep the original evidence and append the new results in `docs/dev/project-management/reviews/00023-add-shell-patterns-skill-v2-build.md`. This keeps test results out of the PRD-only review prompt.

## Module placement

Edit only line 24 of `skills/shell-patterns/SKILL.md`, the shell section of `dev/tests/rulings.test.sh` and Unreleased / Fixed in `CHANGELOG.md`. Keep all eleven rulings, the README row, Python and web probes and historical reports intact. Use temporary scripts inside the runner's private directory.

## Interfaces & contracts

- **Reproduction.** Confirm the original line 24 ends with the flag and names a deletion. Stop on baseline drift. In scratch only, replace deletion with a print before executing. Record the inherited target and the incorrect zero exits for `! true` and `false && true`. Discard scratch. Never execute the original deletion.
- **Status.** On Bash 3.2 an unbound variable can yield zero with an EXIT trap under `set -eu`. Start with `finished=''`. Install `trap 'rc=$?; [ -n "$finished" ] || [ "$rc" -ne 0 ] || rc=1; exit "$rc"' EXIT`. End with `rc=$?; finished=1; exit "$rc"`. Mark success before `exit 0` and before exiting with an already computed status that can be zero. Preserve explicit nonzero exits.
- **Examples.** Run fixed scripts under `set -euo pipefail` using both `bash` and `/bin/bash`. No eval or execution of Markdown. Match the examples against the ruling. For `:`, explicit zero, computed zero, `exit 3`, `! true`, `false && true` and unbound expansion require 0, 0, 0, 3, 1, 1 and nonzero respectively. Export `nope` to the child, then unset it before expansion. Verify the diagnostic. Keep the unguarded 3.2 control (exit and trapped status both zero) and count a skip elsewhere.
- **Ownership.** The status example has no deletion. Line 16 owns cleanup. After successful `mktemp -d`, use one trap with cleanup after status capture. Check that a second trap replaces the first. Use a disposable inherited directory with a sentinel. Require no cleanup output and an intact sentinel. With owned storage require one print of the newly created path, distinct from the caller's, and exit 3. The parent owns the scratch tree.
- **Creation failure.** Start the same combined fixture with inherited storage and a template under a missing parent. Require a failing `mktemp`, nonzero exit, an empty cleanup log (even a blank line fails) and the original sentinel. Install the combined trap only after creation succeeds. Move it before creation in a scratch mutation and record the FAIL line. A failed assignment can clear the inherited variable, so count cleanup calls independently of the printed name.
- **Other probes.** In the print-only local fixture unset the inherited variable, assert `inside` in the function and the unbound diagnostic after return. Match the specific empty-array warning. Pass read arguments as `"$@"` through process substitution. Require first-line success with spaces, success without a terminator, status 1 on empty input and a single line from `yes` with a 30-second subprocess timeout.

## Data flow

The parent supplies fixed case names, environment and private paths. Child scripts report status, output and diagnostics separately. The runner compares them and counts pass, failure and skip totals. A text check compares the executable fixture with the skill, so changing only the advice can fail CI.

## Reuse inventory

- `dev/tests/rulings.test.sh` supplies `check`, `contains`, `skip_test`, temporary storage and the print-only local fixture. Extend `run_with_sigpipe` to forward each argument through Python's existing timed subprocess.
- `dev/bin/release-checks` already runs the suite. Retain the review 1 and triage 00031 inversions. Searches covered trap, exit, finished, mktemp, sentinel, check, skip, run and timeout.

## Alternatives considered

Changing the final assignment alone is the smallest edit. It leaves inherited deletion and explicit successes untested. Extracting code from Markdown would execute untrusted text. Fixed fixtures plus literal comparisons keep deletion out of the replay and test both Bash versions.

## Risks & edge cases

An inherited variable can defeat the nounset case. A repeated phrase can hide a missing warning. A reader that drains the stream can hang CI. Keep controls for each. PRD 00021 can move shell line numbers, so locate fixtures by name. When system Bash changes, retain the explicit skip and run both status matrices. On regression retain the print-only cleanup boundary while correcting the status logic.

## Test strategy outline

Check the safe v1 failures before accepting the fix. In separate scratch copies remove the array warning and the full local declaration. Require the corresponding FAIL lines and discard the copies. Repeat any changed inversion. Verify ShellCheck, the release gate, skip counts, a 60-line maximum and the single-line skill diff. Keep the skill, tests and changelog together. No merge or release.

## Review log

dispatch 1 (claude): cardinal-sin 0, blocker 1, non-blocker 3, question 6

- Native Claude session f29529c9-5a46-4be2-bc62-194382942787 hit its weekly limit before review. Kiro session sess_9c05de23-0032-4f38-a3b7-b897da2f00d9 served claude-opus-5.5 at high effort.
- Blocker resolved in Architecture fit. The checked boxes describe the previous build. This gate still needs fresh verification tasks and a separate evidence record.
- Non-blockers. A failing cleanup replaced exit 3 with 1 on both shells in a scratch probe. Check this during patch validation. The existing owned fixture uses a template under the runner's private directory. The reviewer also suggested plain errexit and pipefail cases beyond the specified matrix.
- Questions. The combined trap uses prose for cleanup placement and literal status logic. The 9feb4a8 skill matches 9567ff0. Test both launch paths even if they coincide. Only version-specific controls need a skip. The unbound diagnostic depends on locale. The subprocess helper belongs to shell ruling 2. Items 00028 through 00030 identify earlier findings covered by this PRD.

dispatch 2: codex unavailable, Claude fallback
dispatch 2 (claude-fallback): cardinal-sin 0, blocker 1, non-blocker 6, question 4

- The nested Codex CLI guard returned 3. Kiro session sess_e9db569a-a4d7-4549-876a-4fa8dae16626 served claude-opus-5.5 at high effort.
- Blocker resolved in Creation failure. An early trap can print even when creation fails. Test the order with a failing creation and a mutation.
- Non-blockers. The reviewer suggested the complete combined matrix, guarding failed cleanup, binding combined trap order, removing just the local keyword in a mutation, specifying the scratch layout and checking the unchanged line 16.
- Questions. Record actual versions separately from paths. Use 9feb4a8 for the baseline. Planning creates the three pending tasks from the direct build history. The older findings are folded into this PRD.

dispatch 3: codex unavailable, Claude fallback
dispatch 3 (claude-fallback): cardinal-sin 0, blocker 0, non-blocker 6, question 3

- The nested Codex CLI guard returned 3. Kiro session sess_134532d6-512c-4bbd-9b7c-927eeb99d670 served claude-opus-5.5 at high effort. No blocker remains.
- Non-blockers. Track direct build history separately, test the cleanup wording and failure path, try an inherited completion flag, record the two Bash versions and keep the one-line ruling readable.
- Questions. The baseline and the older batch findings have the same dispositions as in dispatch 2. Run the scratch test script beside a copied skills tree so its relative paths resolve without touching tracked files.
