# Worktree plan: claude-strunk, master

Follow-ups of the backlog review of 2026-12-10. Report: `docs/dev/project-management/audit-results/backlog-review-2026-12-10.md`.

1. Run the batch: PRDs 00003, 00004, 00007 and 00009 DONE 2026-12-13.
   Ran 2026-12-13 09:33 to 13:33 with `autoclaude` in herdr space `claude-strunk`. Report: `autopilot/reports/202612130934-report.md`.
   Result: 00003, 00004 and 00009 are in `prds/done/`. 00007 stalled at the rework cap with its code on master; step 2 closed it.
2. Triage the deferred findings of the batch DONE 2026-12-13.
   Record: `reviews/202612130934-triage.md` (32 deferred findings, 22 QA findings, 16 review findings, each with its disposition).
   Fixed by hand, with tests. 00007 is in `prds/done/`. The stubs 00010 to 00014 and the replaced PRDs 00006 and 00008 are removed from `prds/hold/`.
   Deferred: intake `intake/new/00015-probe-every-compat-row/` (a probe for each table row and for the alternatives).
3. Push master and check the first run of `.github/workflows/lint.yml` DONE 2026-12-14.
   Expected result: the run is green.
   Result: the first run (`ff283ec`) was red. The runner's own Python 3.14 has setuptools, so `distutils` imports there. `5170156` makes the probes use uv-managed interpreters only; its run is green (run 49243559761).
4. Release: `dev/bin/release minor` DONE 2026-12-14.
   Precondition: this tree and `../claude-plugins` are clean.
   The release is public: it pushes master, the tag and the marketplace entry.
   Result: v0.3.0 is released (commit `96b471f`, tag `v0.3.0`; claude-plugins `8dc5f50`).
>>> 5. Cut over from ponytail to strunk
   State 2026-12-14 10:00: steps 5, 7 and 8 are done. strunk 0.3.0 is installed (`installed_plugins.json`, 2026-12-14 09:31) and its `inject_doctrine.py` prints the doctrine text (exit 0). Step 9 does not apply.
   Next action: the person does steps 10 to 19 of the report ("Gaps") in a terminal outside the agent sandbox. A Claude session cannot do them: `claude plugin uninstall ponytail@ponytail` failed on 2026-12-14 at about 17:41 because the sandbox does not let an agent save `~/.claude/settings.json` (EPERM on the rename). Nothing changed; ponytail 4.7.0 is still installed.
   No loop runs since 2026-12-14 16:14, so the steps can run now. The ponytail hooks (SessionStart, UserPromptSubmit) end with `|| exit 0`, so a live session does not fail when the cache goes.
   After step 18: `installed_plugins.json` also has a ponytail record with scope `project` for `~/git/src/github.com/buvis/home`. Run `claude plugin uninstall ponytail@ponytail --scope project` in that folder. Then commit `~/.claude/settings.json` in the dotfiles repo.
   Follow the report, "Gaps", steps 5 to 19, top to bottom.
   Warning: change only the two ponytail keys of `~/.claude/settings.json`. Do not change `statusLine`.
   Stop at step 9 if the hook prints no doctrine text. Keep ponytail then.
   The person does `/plugin update strunk@buvis-plugins` and the two restarts of Claude Code.
