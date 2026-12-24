# Assumption ledger

## PRD 00022-add-scheduled-run-and-freshness-v1

### Task 1: Fail verify-compat when the compat floor expires

- The floor end and warning dates are hardcoded literals, changed by hand when the floor is raised.
- An expired floor exits 1 before the table check and the matrix run. Both messages go to stderr.
- A malformed `VERIFY_COMPAT_TODAY` is not validated (test seam only).

### Task 2: Lint stale facts-checked stamps

- A stamp counts anywhere on a line, also in a code example. Only the first stamp on a line is checked.
- A stamp dated in the future passes.
- An impossible `LINT_SKILLS_TODAY` makes the linter exit 1 with no message (test seam only).
- "Today" is the local date, not UTC.
