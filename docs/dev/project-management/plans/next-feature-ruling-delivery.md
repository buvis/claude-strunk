# Ruling delivery hook

Scope: Implement PRD 00026. Build only. Merge to master happens in the attended release (main plan step 4).

Split from the [main plan](../../../../../support-backlog-review/docs/dev/project-management/plans/next-support-backlog-review.md) (branch support/backlog-review). Do not push or release here.

>>> 1. [ ] Implement 00026 ruling delivery in the attended release sitting
   run: prd 00026
   Follow [00026](../prds/backlog/00026-ship-ruling-delivery-hook-v1.md) (00023 is done). Check the corrected shell skill before enabling its map.
   Implement the PreToolUse hook, opt-out and once-per-agent delivery. Test the shipped command, concurrent calls, retry after failures and the map against the shipped skills. Keep the full review.
   check: test -f docs/dev/project-management/prds/done/00026-ship-ruling-delivery-hook-v1.md && dev/bin/release-checks
