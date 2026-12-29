# PRD 00021 - Probe the Python rulings outside the compat table

Scope: Finish PRD 00021 v2 on this feature branch. Exclude merge and release.

1. [x] Build the Python ruling probes for PRD 00021
   All five tasks are complete. See the [build report](../reviews/00021-probe-python-rulings-v2-build.md) at `2be5bb3`.
>>> 2. [ ] Resume Autopilot review and close PRD 00021
   run: prd 00021
   Resume `00021-probe-python-rulings-v2.md` at finalize in a fresh session in this worktree.
   Cycle 1 fixed three findings in task 6. See the [review](../reviews/00021-probe-python-rulings-v2-review-1.md).
   [Cycle 2](../reviews/00021-probe-python-rulings-v2-review-2.md) converged at the cap. Task 7 fixed the report.
   Autopilot saved 386 passed, 0 failed and 0 skipped at `4580908`.
   Run every full review lens each cycle, including Alice, Blake and Bob (R1-R5).
   Keep reviewer contexts separate. Preserve model diversity and the Codex implementor guard.
   Verify findings, apply supported fixes and repeat review in fresh sessions. Follow the rework cap and recovery rules.
   After convergence, check the review report, decision audit and ledger. Confirm the v2 PRD is in `prds/done/`.
