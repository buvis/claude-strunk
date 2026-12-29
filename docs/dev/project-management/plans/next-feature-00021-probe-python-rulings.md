# PRD 00021 - Probe the Python rulings outside the compat table

Scope: Finish PRD 00021 v2 on this feature branch. Exclude merge and release.

1. [x] Build the Python ruling probes for PRD 00021
   All five tasks are complete. See the [build report](../reviews/00021-probe-python-rulings-v2-build.md) at `2be5bb3`.
>>> 2. [ ] Resume Autopilot review and close PRD 00021
   run: prd 00021
   Resume `00021-probe-python-rulings-v2.md` at review in a fresh session in this worktree.
   Rerun `dev/bin/release-checks` through Autopilot verification. The build passed, but the parser saved no counts.
   Run every full review lens each cycle, including Alice, Blake and Bob (R1-R5).
   Keep reviewer contexts separate. Preserve model diversity and the Codex implementor guard.
   Verify findings, apply supported fixes and repeat review in fresh sessions. Follow the rework cap and recovery rules.
   After convergence, check the review report, decision audit and ledger. Confirm the v2 PRD is in `prds/done/`.
