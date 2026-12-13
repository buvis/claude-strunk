# Worktree plan: claude-strunk, master

Follow-ups of the backlog review of 2026-12-10. Report: `docs/dev/project-management/audit-results/backlog-review-2026-12-10.md`.

>>> 1. Run the batch: PRDs 00003, 00004, 00007 and 00009
   Started 2026-12-13 09:33 with `autoclaude` in herdr space `claude-strunk`.
   Expected result: the four PRDs are in `prds/done/`.
   - [x] 00003
   - [x] 00004
   - [ ] 00007
   - [ ] 00009
2. Triage the deferred findings of the batch
   Sources: the stubs in `prds/hold/` and "Deferred to Batch End" in `autopilot/reports/202612130934-report.md`.
   Wait for: the batch ends. Then triage all findings in one pass, before the release.
   - [ ] `00010-triage-r4-ci-accepts-a-lowercase-only-skill-md-v1.md` (R4 of 00003)
      Confirmed 2026-12-13: `dev/bin/lint-skills` counts with `find -iname`, so a lowercase-only `skill.md` passes on Linux. `dev/bin/release-checks` passes it on macOS too. Fix: require the exact name `SKILL.md`, with a regression test.
   - [ ] 00003: R1, R2 and R3 (medium)
   - [ ] `00011-triage-the-changelog-entries-and-disposition-ta-v1.md` (the commit-record finding of 00004)
   - [ ] 00004: nine wrong rows in the compat table
   - [ ] Remove `prds/hold/00006-publish-github-releases-v1.md`
      claude-plugins PRD 00007 (`guard-branch-and-publish-github-release`, 2026-12-13) replaces it.
3. Push master and check the first run of `.github/workflows/lint.yml`
   Expected result: the run is green.
4. Release: `dev/bin/release minor`
   Precondition: this tree and `../claude-plugins` are clean.
   The release is public: it pushes master, the tag and the marketplace entry.
5. Cut over from ponytail to strunk
   Follow the report, "Gaps", steps 5 to 19, top to bottom.
   Warning: change only the two ponytail keys of `~/.claude/settings.json`. Do not change `statusLine`.
   Stop at step 9 if the hook prints no doctrine text. Keep ponytail then.
   The person does `/plugin update strunk@buvis-plugins` and the two restarts of Claude Code.
