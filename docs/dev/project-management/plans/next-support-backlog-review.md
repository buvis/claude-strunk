# Strunk backlog delivery

Scope: Deliver the six reviewed PRDs and their recorded release checks. Reuse the reviewed 00021 and 00023 builds. Keep the 00025 code in buvis/claude-plugins. Release in an attended session.

The [backlog review](../audit-results/backlog-review-2026-12-29.md) records the original NO-GO. PRD 00023 reached master in PR #2 at `37b2960`. PRD 00021 reached master in PR #3 at `1edb44b`. Use the named steps.

All four unimplemented PRDs have implementation steps below: 00025, 00015, 00032 and 00026. This plan tracks 00025 through review and delivery even though its code belongs to the central marketplace repo.

1. [x] Integrate the reviewed 00021 build into this worktree
   run: session
   Bring in `feature/00021-probe-python-rulings` at `07e51d6` or its verified successor. This revision already combines the reviewed Python build with the merged shell fix. Verify both regression suites and both done records in the combined worktree.
   check: test -f docs/dev/project-management/prds/done/00021-probe-python-rulings-v2.md && test -f docs/dev/project-management/prds/done/00023-add-shell-patterns-skill-v2.md && dev/bin/release-checks
2. [x] Implement and deliver 00025 release-tag pinning in buvis/claude-plugins
   run: session
   Use the [held spec](../prds/hold/00025-pin-central-install-to-release-tag-v1.md) in a worktree of the target repo. Allocate an ID there if needed and re-ground before planning.
   Implement tag-specific manifest validation and the release stamp that updates the version and tag together. Update recovery messages and cover first pins, later pins and failed validation with offline tests.
   Delivered: buvis/claude-plugins master `aeb4d17` (feature `606cdca`), destination PRD 00008 in prds/done. Fresh review APPROVED. Both checks pass on that revision.
   Use the fresh review workflow. Verify `node --test scripts/validate-versions.test.mjs` and `bash scripts/test_release_plugin.sh` on the delivered target revision. Record its commit and any destination PRD ID here before completing this step.
>>> 3. [ ] Implement 00015 compat row coverage
   run: prd 00015
   Follow [00015](../prds/backlog/00015-probe-compat-table-rows-v1.md). Measure the baseline, give each row and PEP 594 module a stable identity, then require a probe or a checked exemption for each item. Record exemption evidence for the attended stamp.
   check: test -f docs/dev/project-management/prds/done/00015-probe-compat-table-rows-v1.md && dev/tests/sweep-compat-table.test.sh && dev/bin/release-checks
4. [ ] Implement 00032 compat alternative coverage
   run: prd 00032
   Follow [00032](../prds/backlog/00032-probe-compat-alternatives-v1.md) after 00015. Check the real 3.11 alternatives and their version marks. Follow the PRD stop rule if a ruling needs correction.
   Match every alternative span to its probe or exemption. Exercise the version boundaries in the existing matrix and verify that changed spans and marks fail. Carry both PRDs' exemption evidence into the attended skill stamp.
   check: test -f docs/dev/project-management/prds/done/00032-probe-compat-alternatives-v1.md && dev/tests/verify-compat-table-crosscheck.test.sh && dev/bin/release-checks
5. [ ] Implement 00026 ruling delivery in the attended release sitting
   run: prd 00026
   Follow [00026](../prds/backlog/00026-ship-ruling-delivery-hook-v1.md) (00023 is done). Check the corrected shell skill before enabling its map.
   Implement the PreToolUse hook, opt-out and once-per-agent delivery. Test the shipped command, concurrent calls, retry after failures and the map against the shipped skills. Keep the full review.
   check: test -f docs/dev/project-management/prds/done/00026-ship-ruling-delivery-hook-v1.md && dev/bin/release-checks
6. [ ] Stamp compat exemption facts, verify delivery and release
   From the live checkout with the central marketplace repo beside it, use the attended release path. Apply the checked dates to the compat skill, run the gate and verify the combined work reached master. Confirm the new tag, matching central pin, and isolated install and update. Update invariant 7 and its status after the probes pass. Mark the held copy of 00025 complete when its target work and these checks are verified.
7. [ ] Verify public delivery and retire the private route
   Use the owner migration in the 00026 discovery. Check one attributed section on the first Python access and none on a repeat. Preserve review launcher suppression and verify dispatch parity before retiring the private route.
