# Strunk backlog delivery

Scope: Deliver the six reviewed PRDs and their recorded release checks. Reuse the reviewed 00021 and 00023 builds. Keep the 00025 code in buvis/claude-plugins. Release in an attended session.

The [backlog review](../audit-results/backlog-review-2026-12-29.md) records the current NO-GO. Use the named steps. A generic batch can select 00021 or 00023 and rebuild work that already exists.

>>> 1. [ ] Prepare 00021 and 00023 for integration on one branch
   run: session
   Start with the reviewed 00021 branch at `3970dad`, then bring in 00023 at `a915dd1`. Reconcile the shared ruling tests, changelog, Autopilot logs and project notes against current master. Keep both sets of regression tests and done records. Verify the combined diff against both reviewed branches.
   check: test -f docs/dev/project-management/prds/done/00021-probe-python-rulings-v2.md && test -f docs/dev/project-management/prds/done/00023-add-shell-patterns-skill-v2.md && dev/bin/release-checks
2. [ ] Deliver 00025 in buvis/claude-plugins
   run: session
   Use the [held spec](../prds/hold/00025-pin-central-install-to-release-tag-v1.md) in a worktree of the target repo. Allocate an ID there if needed. Re-ground against that repo before planning. Use the fresh review workflow. Verify the validator and release-script tests on the delivered revision before the Strunk release.
3. [ ] Implement 00015 compat row coverage
   run: prd 00015
   check: test -f docs/dev/project-management/prds/done/00015-probe-compat-table-rows-v1.md && dev/tests/sweep-compat-table.test.sh
4. [ ] Implement 00032 compat alternative coverage
   run: prd 00032
   Before adding the manifest, check the real 3.11 alternatives and their version marks. Follow the PRD stop rule if a ruling needs correction. Bring both PRDs' verified exemption evidence into the attended skill stamp.
   check: test -f docs/dev/project-management/prds/done/00032-probe-compat-alternatives-v1.md && dev/bin/verify-compat
5. [ ] Implement 00026 ruling delivery in the attended release sitting
   run: prd 00026
   Check the corrected shell skill before enabling its map. Keep the host contract, the recorded per-agent behavior and the full review.
   check: test -f docs/dev/project-management/prds/done/00026-ship-ruling-delivery-hook-v1.md && dev/bin/release-checks
6. [ ] Stamp compat exemption facts, verify delivery and release
   From the live checkout with the central marketplace repo beside it, use the attended release path. Apply the checked dates to the compat skill, run the gate and verify the combined work reached master. Confirm the new tag, matching central pin, and isolated install and update. Update invariant 7 and its status after the probes pass. Mark the held copy of 00025 complete when its target work and these checks are verified.
7. [ ] Verify public delivery and retire the private route
   Use the owner migration in the 00026 discovery. Check one attributed section on the first Python access and none on a repeat. Preserve review launcher suppression and verify dispatch parity before retiring the private route.
