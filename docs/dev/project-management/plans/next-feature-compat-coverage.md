# Compat coverage

Scope: Implement PRDs 00015 and 00032 (gate-only). Change nothing in skills/, hooks/ or .claude-plugin/. No release.

Split from the main plan (next-support-backlog-review.md) (branch support/backlog-review). Do not push or release here.

1. [x] Implement 00015 compat row coverage
   run: prd 00015
   Follow [00015](../prds/done/00015-probe-compat-table-rows-v1.md). Measure the baseline, give each row and PEP 594 module a stable identity, then require a probe or a checked exemption for each item. Record exemption evidence for the attended stamp.
   At `7988ee7`, the gate missed 47 of 83 row deletions and 16 of 19 module deletions.
   Review converged at cycle 2 ([review 2](../reviews/00015-probe-compat-table-rows-v1-review-2.md), `cea4bce`).
   Step 4 of the parent plan (the attended release) carries two edits under `skills/check-python-compat/`.
   Use the [exemption evidence](../audit-results/compat-row-coverage-baseline.md#exemption-evidence) to update `facts checked` in `SKILL.md`.
   Fix the [table defects](../audit-results/compat-row-coverage-baseline.md#table-defects-found) in `references/compat-table.md`.
   check: test -f docs/dev/project-management/prds/done/00015-probe-compat-table-rows-v1.md && dev/tests/sweep-compat-table.test.sh && dev/bin/release-checks
>>> 2. [ ] Implement 00032 compat alternative coverage
   run: prd 00032
   Follow [00032](../prds/backlog/00032-probe-compat-alternatives-v1.md) after 00015. Check the real 3.11 alternatives and their version marks. Follow the PRD stop rule if a ruling needs correction.
   Match every alternative span to its probe or exemption. Exercise the version boundaries in the existing matrix and verify that changed spans and marks fail. Carry both PRDs' exemption evidence into the attended skill stamp.
   check: test -f docs/dev/project-management/prds/done/00032-probe-compat-alternatives-v1.md && dev/tests/verify-compat-table-crosscheck.test.sh && dev/bin/release-checks
