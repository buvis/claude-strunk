# Decision Audit Log: 00022-add-scheduled-run-and-freshness-v1

PRD: `00022-add-scheduled-run-and-freshness-v1.md`
Started: 2026-12-24T15:58:20Z
Completed: 2026-12-24T15:58:20Z
Autonomous: 8  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: A malformed `VERIFY_COMPAT_TODAY` fails open. `2027/11/01` makes both integer comparisons fail, the matrix runs and the driver exits 0; `2027-11-1` compares as a smaller integer and passes silently. Reject any value that does not match YYYY-MM-DD with a message that names the variable, and add a regression test

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: The PRD asks for one constant (the floor end date), but the script holds two: `floor_warn` is a hand-computed "floor_end minus 90 days" and nothing checks that they agree. If a later floor raise changes only `floor_end`, the warning window is silently wrong. Derive the warning date from `floor_end`

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: An impossible or malformed `LINT_SKILLS_TODAY` stops the linter with no message that names the variable; for an impossible date (`2027-02-30`) there is no output at all. Validate the format and the calendar date, report the offending value, and test both failure paths

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: The stamp pattern is not anchored to a whole line, so a stamp quoted in prose is also aged and can fail the lint. The spec says "a stamp line in that form". Anchor the expression to the entire line and test that prose containing an old example passes

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: A mistyped stamp such as `<!-- facts checked: 2026-12-2 -->` or `<!--facts checked: 2026-12-22-->` does not match the regex, so the skill counts as unstamped and never expires. Report a comment line that starts as a facts-checked stamp but is not in the exact form

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: A future-dated stamp (for example the typo `2062-12-22`) passes until a year after that date, so it postpones the freshness check with no signal

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: Row 1 of the invariant status table still lists PRD 00022 (date stamps) as an open gap, although this diff delivers the stamps and their lint rule. The file says "Update a row when its PRD is done"

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T15:58:20Z

**Decision**: AGENTS.md says the linter fails "365 days after" the stamp date, but a stamp exactly 365 days old passes and the failure starts on day 366. Change it to "More than 365 days after"

**Choice**: auto-fixed

**Rationale**: fixed by review-close
