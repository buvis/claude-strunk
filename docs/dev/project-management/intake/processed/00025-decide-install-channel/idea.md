# Decide the install channel: master is live to new installers

Status: processed, specced as PRD 00025. Recorded 2026-12-22.

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, findings M11 and L10. The QA report of 2026-12-13 had one instance of this (finding 9); the triage closed the instance, not the class.

## Idea

The central marketplace entry for strunk names the repository URL with no tag and no commit. A new install takes the head of master and labels it with the version of the entry. On 2026-12-22 the installed "0.3.0" was commit `bc9ddd2`, one commit after the tag `v0.3.0`. So each push to master reaches new installers at once, before `dev/bin/release-checks` and before a version bump. Corrections after the v0.2.0 tag shipped as "0.2.0" for five months.

A pin is not possible today: `scripts/validate-versions.mjs` of `buvis/claude-plugins` refuses an entry with `ref`, `sha` or `path` (lines 58-59 on 2026-12-22), because its check reads only the root of the default branch.

The person must choose one. The choice applies to all buvis plugins, so the work belongs in `buvis/claude-plugins`.

1. **Pin the entry to the release tag.** The release script writes `ref: v<version>` into the central entry, and the validator learns to read a tag. Good: the version label is the content. Bad: a change to the shared validator and script, for seven plugin repos. Ugly: whether Claude Code honors `ref` for a URL source, and how an update then behaves, must be checked first.
2. **Develop on a branch, merge at the release.** Product changes go to a `release/<version>` branch and reach master only with the version bump. Good: no change to the marketplace. Bad: the autopilot loop works on master today, and each repo needs the habit. Ugly: one direct commit to master breaks it with no signal.
3. **Keep master as the channel and add a signal.** CI fails on master when `skills/`, `hooks/` or `.claude-plugin/` differ from the latest tag and the version is not bumped. Good: small, and inside this repo. Bad: master is red between a fix and its release, which is the normal state of a batch. Ugly: a red that people learn to ignore.

Until the decision: invariant 7 of `AGENTS.md` (commit a product change and release it in one sitting).

## Notes

- The same entry ships the whole repository: `docs/` and `dev/` (about 572K) beside 72K of skills. Whether each user downloads all of it was not confirmed. Option 1 or a `path` source would also answer that.
- The project-scope install in `buvis/home` is still 0.2.0 (`~/.claude/plugins/installed_plugins.json`), and the cache keeps `strunk/0.2.0`.
