# Worktree plan: claude-strunk, master

Follow-ups of the backlog review of 2026-12-10. Report: `docs/dev/project-management/audit-results/backlog-review-2026-12-10.md`.

>>> 1. Run the batch: PRDs 00003, 00004, 00007 and 00009
   Started 2026-12-13 09:33 with `autoclaude` in herdr space `claude-strunk`.
   Expected result: the four PRDs are in `prds/done/`.
   - [x] 00003
   - [ ] 00004
   - [ ] 00007
   - [ ] 00009
2. Triage the PRDs that the batch parked in `prds/hold/`
   So far: `00010-triage-r4-ci-accepts-a-lowercase-only-skill-md-v1.md` (2026-12-13).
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
