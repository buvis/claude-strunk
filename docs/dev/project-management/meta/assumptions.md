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

### Task 5: Tail sweep, dev/bin/lint-skills (replaces the Task 2 notes on anywhere-on-a-line, future dates and `LINT_SKILLS_TODAY`)

- A stamp is a line that opens a "facts checked" comment; prose that quotes one is ignored.
- A stamp-form line inside a fenced code block is still checked.
- An empty `LINT_SKILLS_TODAY` falls back to the system clock.
- A stamp line with CRLF endings counts as mistyped.
- Other letter case (`Facts Checked`) is not detected.

### Task 6: Tail sweep, dev/bin/verify-compat

- `VERIFY_COMPAT_TODAY` is checked for form and month/day ranges, not for calendar validity (30 February passes).
