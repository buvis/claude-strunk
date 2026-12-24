---
design: skip
default_model: sonnet
model_tier_rationale: small wiring with exact values; the date rule has a named test
---

# Find stale rulings on a schedule, not on release day

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, finding M14.

## Problem

The gate runs only on a push or a pull request (`.github/workflows/lint.yml:2-5`). A new pytest, a new `uv`, or a changed runner image can break a probe on any day, and the break shows only at the next push, which is often the release. Two dated events have no plan and no signal. Python 3.11, the floor of the compat table, reaches its end of life in October 2027, and Python 3.16 is due in the same month. The interpreter list is fixed at `dev/bin/verify-compat:15`, and `uv` keeps serving an interpreter after its end of life, so the gate will stay green while the skill teaches an expired floor. This happened once: PRD 00004 exists because the 3.10 floor expired with no signal. The rulings that no probe can reach (Core Web Vitals limits, the major version of a GitHub action, Playwright device names) have no date at all.

## Solution

Add a weekly run. Add a dated warning to the compat driver that turns into a failure when the floor has expired. Give each skill that holds facts no probe can reach a "checked on" stamp, and make the linter fail when a stamp is older than 12 months.

## Requirements

### Must have

- `.github/workflows/lint.yml` gains two triggers: a schedule trigger with the cron line `17 5 * * 1` (Monday 05:17 UTC) and a manual dispatch trigger.
- `dev/bin/verify-compat` holds one constant: the end-of-life date of the floor version, `2027-10-31`. From 90 days before that date it prints a warning line that starts with `WARNING: the compat floor 3.11 ends on`. After that date it exits non-zero with a line that starts with `Error: the compat floor 3.11 expired on` and names `skills/check-python-compat/references/compat-table.md`.
- The date comes from the system clock. An environment variable `VERIFY_COMPAT_TODAY` (format `YYYY-MM-DD`) replaces the clock, for the test only; the release gate does not set it.
- `dev/tests/verify-compat-probes.test.sh` gains three cases with that variable: a date before the window (no warning), a date inside the window (warning, exit 0), a date after the end (error, exit non-zero).
- Freshness stamps: `skills/web-performance/SKILL.md`, `skills/e2e-testing/SKILL.md`, `skills/frontend-patterns/SKILL.md` and `skills/web-security/SKILL.md` each gain one last line in this exact form: `<!-- facts checked: 2026-12-22 -->`. The date is the day of the fact-check of the assessment. A later PRD that re-checks a skill moves its date.
- `dev/bin/lint-skills` gains one rule: a stamp line in that form, in any `SKILL.md`, must hold a valid date that is not more than 365 days before today. A skill with no stamp passes. The same `LINT_SKILLS_TODAY` pattern as above replaces the clock for the test.
- `dev/tests/lint-skills.test.sh` gains two cases: a stamp of today minus 366 days fails; a stamp of today minus 10 days passes.
- `AGENTS.md`, section "Recurring work", gains the two dated events with their trigger (the warning and the lint failure).
- No `CHANGELOG.md` entry for the workflow and the scripts. The stamps are HTML comments and change nothing that a user sees.

### Nice to have

- None.

## Implementation

### Module: workflow
- **Location**: `.github/workflows/lint.yml`
- **Responsibility**: Run the gate each week and on demand.
- **Exports**: none.

### Module: compat driver
- **Location**: `dev/bin/verify-compat`, `dev/tests/verify-compat-probes.test.sh`
- **Responsibility**: The dated warning and failure for the floor version.
- **Exports**: environment variable `VERIFY_COMPAT_TODAY` (test seam).
- **New symbols**: `VERIFY_COMPAT_TODAY`

### Module: freshness stamps
- **Location**: `dev/bin/lint-skills`, `dev/tests/lint-skills.test.sh`, `skills/web-performance/SKILL.md`, `skills/e2e-testing/SKILL.md`, `skills/frontend-patterns/SKILL.md`, `skills/web-security/SKILL.md`, `AGENTS.md`
- **Responsibility**: A date on each skill whose facts no probe can reach, and a rule that the date is not old.
- **Exports**: environment variable `LINT_SKILLS_TODAY` (test seam).
- **New symbols**: `LINT_SKILLS_TODAY`

### Dependencies
- workflow: No dependencies.
- compat driver: No dependencies.
- freshness stamps: No dependencies. Premise: `AGENTS.md` exists and has a "Recurring work" section (written on 2026-12-22). If not, add the section.

## Tasks

### Phase 0: Foundation
- [ ] Add the three date cases to `dev/tests/verify-compat-probes.test.sh`, then the date logic to `dev/bin/verify-compat` - Acceptance: the test file exits 0; the three cases are named in its output. The date arithmetic uses no feature that bash 3.2 lacks and no flag of the date command that only GNU has (macOS has the BSD one); compare the dates as `YYYYMMDD` integers.
- [ ] Add the two stamp cases to `dev/tests/lint-skills.test.sh`, then the rule to `dev/bin/lint-skills` - Acceptance: the test file exits 0; `dev/bin/lint-skills` exits 0 on the repo.

### Phase 1: Core
- [ ] Add the stamp line to the four skills and the section text to `AGENTS.md` (depends on: Phase 0) - Acceptance: `rg -c "facts checked: 2026-12-22" skills` prints 1 for each of the four files; `dev/bin/lint-skills` exits 0; `rg -c "2027-10" AGENTS.md` prints 1 or more.
- [ ] Add the two triggers to `.github/workflows/lint.yml` - Acceptance: `rg -c "schedule:|workflow_dispatch:|17 5 \* \* 1" .github/workflows/lint.yml` prints 3.

## Success Criteria

- `dev/bin/release-checks` exits 0 today, and exits non-zero with `VERIFY_COMPAT_TODAY=2027-11-01`.
- A probe that an upstream release breaks turns the weekly run red within seven days.
- A skill whose stamp is older than 12 months fails the linter.
