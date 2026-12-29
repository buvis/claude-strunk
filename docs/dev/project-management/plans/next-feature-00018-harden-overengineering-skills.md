# PRD 00018 v2 - Correct the harvest-debt scan and ledger

Scope: Finish [00018 v2](../prds/done/00018-harden-overengineering-skills-v2.md) on `feature/00018-harden-overengineering-skills` only.

The branch work is complete. Stop here. Do not open a PR, merge, change master, release, start another PRD or run a loop.

1. [x] Reproduce the missed markers and false ledger entries
   The [build report](../autopilot/reports/00018-harden-overengineering-skills-v2-build.md) records 12 failures on v1.
2. [x] Fix the scan and keep only genuine shortcuts in the ledger
   Commit `12ff181` finds all four sample markers. Only the docstring describes a shortcut.
3. [x] Review the fix and test the two missing ledger rules
   Pat closed R1 after `eed8ba9`. The [review](../reviews/00018-harden-overengineering-skills-v2-review-1.md) records 420 passes, zero failures and zero skips.
4. [x] Finalize PRD 00018 v2 and push the feature branch
   Commit `141322f` records [3 completed tasks in 1 cycle](../autopilot/reports/202612291441-report.md). No findings remain open.
>>> 5. [ ] Close this plan after 00018 reaches master (waiting for integration)
   Wait check: `git merge-base --is-ancestor eed8ba9 origin/master || git diff --quiet eed8ba9 origin/master -- skills/harvest-debt/SKILL.md dev/tests/hooks.test.sh`
   Check only. Integration requires separate instructions. Keep the worktree and branch intact.
