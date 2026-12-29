# Decision Audit Log: 00023-add-shell-patterns-skill-v2

PRD: `00023-add-shell-patterns-skill-v2.md`
Started: 2026-12-29T21:52:39Z
Completed: 2026-12-29T21:52:39Z
Autonomous: 23  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Direct build lacked Autopilot evidence and a clean review baseline.

**Choice**: Recheck the three tasks against 9feb4a8 and move build evidence to a sibling report.

**Rationale**: Intake reviewer /root/prd_intake (native Codex, high) confirmed the baseline matches 9567ff0, the PRD requirements are unchanged and invariant 7 requires a decision before committing skill work.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Design and failure paths for 00023 v2

**Choice**: Use fixed Bash fixtures, separate status from owned cleanup, and test creation and cleanup failure.

**Rationale**: Three high-effort Kiro Claude Opus 5.5 design passes closed both blockers. The design review log records session IDs, quota and nesting guards, all other observations and questions. Both Bash versions replaced exit 3 with 1 on failed cleanup in a scratch experiment.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Autopilot normally commits tests separately, but project invariant 1 and PRD task 2 require the probes in the skill commit.

**Choice**: Keep the tests and skill together. Preserve the test-only diff in scratch and perform the adversarial and red checks before the implementation.

**Rationale**: The same-commit rule covers every new fact, and the old test runner includes the forbidden generic deletion. The adversary must use the current safe tests in a scratch tree.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Invariant 7 and PRD 00023 release exclusion

**Choice**: User authorized signed commits and pushes only to feature/00023-add-shell-patterns-skill without release. Continue all reviews, rework and audits. Do not merge or release.

**Rationale**: Explicit user exception for PRD 00023 only.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Task 2 Pat wording and combined guard findings

**Choice**: Add one correction task after fixture evidence. Keep skill, probes and changelog in one commit.

**Rationale**: The user requested verified fixes. Both captures are identical. Removing the combined guard passed all 163 tests at 15aa67c. The four other notes concern style or covered cases.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Task 3 Pat findings at 402d361

**Choice**: Check indented advice after a blank line and unfinished owned cleanup in task 4.

**Rationale**: Both incorrect variants passed all 163 checks. The new evidence belongs with the task 4 result.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Task 4 changelog wording

**Choice**: Clarify the scope of the temporary storage condition in the build documentation.

**Rationale**: The status rule also applies without storage. Pat flagged the ambiguity after a2d8d4c.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R4. The stdout check for inherited cleanup cannot fail.

**Choice**: discarded

**Rationale**: A print-only inherited path in the normal case failed this check on both shells.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R5. The harness has its own cleanup-only trap outside the shell section.

**Choice**: discarded

**Rationale**: Single voice. The harness setup predates this change and falls outside the specified shell section. Verification rejects missing summaries.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R6. The blind review had no shell or test results.

**Choice**: discarded

**Rationale**: Single voice. The PRD-only review intentionally excluded test evidence. The coordinator checked the build record.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R7. The recorded test revision predates the review head.

**Choice**: discarded

**Rationale**: Single voice. Git shows only store changes between these revisions. The verification applies.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R8. Line 24 is long and refers to the existing temporary directory rule.

**Choice**: discarded

**Rationale**: Single voice. The PRD requires a single changed line and separate ownership of cleanup.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R9. Dispatch metrics appear in two files.

**Choice**: discarded

**Rationale**: Single voice. Autopilot maintains the ledger mirror by design.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R10. The sentinel and path checks are redundant for a print-only fixture.

**Choice**: discarded

**Rationale**: Single voice. The PRD requires both checks. A fixture that retains the inherited path fails the inequality.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Cycle 1 R11. The runner extracts the status trap twice.

**Choice**: discarded

**Rationale**: Single voice. The shared extraction in R1 already covers this suggestion.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: The combined trap can drift from line 24. Check that the fixed owned.sh trap matches the finished.sh trap with the documented cleanup clause immediately after status capture. Reuse the status trap and clause in the text checks.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: A computed early exit marks completion before expanding "$status". An unset status then returns success on Bash 3.2. Expand it before marking completion. Bind the example to fixed unset, zero and nonzero probes on both shells. Keep line 24, probes and changelog together.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: The endless-read check accepts 0:y even when its helper fails or times out after printing. Require both a zero helper status and the expected output.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: The blind reviewer could not verify the suite, ShellCheck, both status matrices or the fail-first run.

**Choice**: Cycle 2 R1 discard

**Rationale**: Single voice. Blake marked B1 and B15 fail for lack of access. The build record and cycle 1 rework notes contain the fail-first results. The gate reused 201 passing tests. ShellCheck exited 0 in cycle 2. All nine fixed status cases passed on each shell with inherited variables and print-only probes.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: The blind copy omitted the build, inversion and inventory records.

**Choice**: Cycle 2 R2 discard

**Rationale**: Single voice. The detached copy excluded project records by design. Git lists the v2 build record, v1 review 1, triage 00031 and the December 24 inventory at the reviewed commit. The historical records are unchanged. The v2 build record includes the new read and trap inversions.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: Line 16 could lose the cleanup command without failing its text check.

**Choice**: Cycle 2 R3 discard

**Rationale**: Single voice. Confirmed. Line 397 checks the creation fragment. Line 16 still contains the command and its probe uses the same command after creation. The PRD changes line 24 only. The single-voice rule excludes this medium finding from the sweep.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: The stdout check cannot detect inherited cleanup.

**Choice**: Cycle 2 R4 discard

**Rationale**: Single voice. Cycle 1 R4 already tested this claim. Replacing the normal case with a print of the inherited path produced nonempty output on both shells. That fails the empty-output assertion. The sentinel survived.

### [autonomous] 2026-12-29T21:52:39Z

**Decision**: The extraction fallback might call an undefined fail_test function.

**Choice**: Cycle 2 R5 discard

**Rationale**: Single voice. The suggested search returned one definition at dev/tests/rulings.test.sh:17. It increments the failure count and prints the failure. VERIFY not queued: command shape. The search is a source inspection.
