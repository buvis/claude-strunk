---
default_model: opus
model_tier_rationale: preserve exit status on two Bash versions while keeping cleanup confined to owned paths
---

# Correct the shell-patterns EXIT trap

Supersedes 00023 v1 at 9567ff0. Source: `docs/dev/project-management/reviews/00023-add-shell-patterns-skill-v1-review-2.md`, especially R1-R6 and R12-R13.
Batch 202612241334 ownership: 00028 4befff0af0b3 (stall), 00029 b316715e8016 (status), 00030 d0d3d905dce3 (inherited path). The completed locale proof is in triage 00031.

## Problem

The completion flag at `skills/shell-patterns/SKILL.md:24` turns a final failing negation or AND list into success. Its generic trap also deletes a path the caller might have supplied. The probe creates its own directory and tests neither failure.

## Solution

Separate status handling from cleanup. Test the actual advice on the PATH Bash and the system Bash. Keep all eleven rulings, the README row and the existing probes.

## Requirements

### Must have

- Rewrite only line 24 of the skill. Keep the Bash 3.2 warning and completion guard because an unbound variable can otherwise return success. Capture the last status before setting the flag, then exit with that status. Mark completion before any explicit successful exit, including a computed zero. Preserve explicit nonzero exits.
- Remove deletion from the generic example. Line 16 owns cleanup after successful temporary directory creation. Clarify how to combine the two in line 24 because a second EXIT trap replaces the first. Use one trap when both apply. Never delete an inherited path.
- In the shell section of `dev/tests/rulings.test.sh`, test the documented status logic without deletion. Bind the examples to the skill text. Use fixed cases, no eval. Unset the variable before each unbound-variable test. Keep the print-only local-scope fixture. Check its local value inside the function and its absence after return.
- Expected statuses under the strict settings of the skill, on both shells: `:` gives 0, explicit and computed zero give 0, `exit 3` gives 3, `! true` and `false && true` each give 1, an unset variable gives nonzero. An inherited temporary path stays untouched. Use a disposable sentinel and a print-only cleanup stand-in. Never run the old generic deletion.
- Keep the Bash 3.2 control that demonstrates the unguarded failure. Count its skip on other hosts. Match the empty-array sentence specifically because a phrase shared with line 24 masks its removal.
- Preserve the finite, empty, unterminated and endless read cases. Bound the endless case with the existing subprocess timeout pattern. Pass arguments without word splitting. Update `CHANGELOG.md` under Unreleased with the ruling correction in its commit. No release task.

### Nice to have

- None.

## Implementation

### Module: shell probes
- **Location**: `dev/tests/rulings.test.sh`
- **Responsibility**: Check the status matrix, cleanup boundary, read cases and skill text.
- **Exports**: `dev/tests/rulings.test.sh`

### Module: shell advice
- **Location**: `skills/shell-patterns/SKILL.md`, `CHANGELOG.md`
- **Responsibility**: State and record the safe EXIT rule.
- **Exports**: The existing shell-patterns skill.

### Dependencies
- shell probes: No dependencies (foundation). Locate shell cases by name because 00021 can move the Python section.
- shell advice: Depends on [shell probes].

## Tasks

### Phase 0: Foundation
- [ ] Reproduce the status and ownership defects (no deps) - Acceptance: Recheck the premise that line 24 sets the flag last and deletes a path. Stop and report drift. Using a print-only stand-in, record failing negation and AND-list checks against v1 and the inherited path the old example would remove. Use a scratch copy and discard it after recording the results.

### Phase 1: Core
- [ ] Add the Phase 0 regression cases, then correct the EXIT advice, probes and changelog together (depends on: Phase 0) - Acceptance: Recheck the old advice and stop on drift. Watch the new tests fail on the old advice first. The corrected status matrix passes with an inherited path and an exported test variable. Verify the sentinel survives, cleanup runs once for owned storage, and the Bash 3.2 control runs on that shell or reports its skip. The skill stays within 60 lines.
- [ ] Check the shell fixtures and text guards (depends on: EXIT correction) - Acceptance: The read and local-scope checks pass. In a scratch copy, removing only the array warning fails its text check. Removing the local declaration fails the inside-value check. Restore both before the final run.

## Success Criteria

- `dev/bin/release-checks` and `shellcheck dev/tests/rulings.test.sh` exit 0. Report skips. Preserve all Python and web checks.
- Retain the inversion evidence for rulings 2, 3, 4, 6 and 10 in `docs/dev/project-management/reviews/00023-add-shell-patterns-skill-v1-review-1.md` and ruling 7 in triage 00031. Repeat any whose tested expectation changes and record its FAIL line. Keep the script inventory in `docs/dev/project-management/audit-results/shell-ruling-breaks-2026-12-24.md` as historical evidence. Fixing those scripts is outside scope.
