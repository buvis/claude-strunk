# Discovery: Pin the central marketplace entry to the release tag

## Classification
Depth: comprehensive | Date: 2026-12-29
Source: `idea.md` beside this file.

## Problem
The central entry for strunk in `buvis/claude-plugins` names the repository URL with no `ref`. A new install takes the head of master and labels it with the entry's version. On 2026-12-22 the installed "0.3.0" was `bc9ddd2`, one commit after tag `v0.3.0`. A push to master reaches new installers before `dev/bin/release-checks` runs and before a version bump. Corrections after `v0.2.0` shipped as "0.2.0" for five months. The same entry shape serves all 16 URL-source plugins in the central file, so the class is shared. Invariant 7 in `AGENTS.md` is only a habit rule.

## Requirements

### Must have
- The release script of `buvis/claude-plugins` (`scripts/release-plugin`) writes `"ref": "v<version>"` into the plugin's central entry, next to the version bump it already does.
- `scripts/validate-versions.mjs` accepts `ref` on an entry. It reads `.claude-plugin/plugin.json` at that ref, not at the head of master or main, and still fails when the manifest name or version differs from the entry.
- The validator still refuses `sha` and `path` until a decision covers them. It refuses a `ref` that is not `v<version>` of the entry.
- A test in `scripts/validate-versions.test.mjs` for each new rule, and one in `scripts/test_release_plugin.sh` that the release writes `ref`.
- strunk's entry gets `ref: v0.3.0` through its next release, not by hand.
- Rollout is one plugin first (strunk). The other repos get the entry on their next release. The validator accepts both shapes (with and without `ref`) during the transition.
- After rollout, `AGENTS.md` invariant 7 and `docs/invariants.md` row 7 change from "commit and release in one sitting" to the new rule. A changelog entry in `claude-plugins`, if it keeps one.

### Nice to have
- A final check in the release script that `git ls-remote --tags` shows `v<version>` before it bumps the central entry.

### Out of scope
- Options 2 (release branches) and 3 (red CI signal on master).
- The 572K of `docs/` and `dev/` in the install (finding L10). Moving the plugin to a `git-subdir` source or an `archive` is a separate decision. It is not needed for the pin.
- Pinning by `sha`. A tag can move; this repo only creates tags through `dev/bin/release`, so the tag is stable in practice.
- Updating installs that exist already (`buvis/home` project scope is on 0.2.0).

## Constraints
- The change lives in `buvis/claude-plugins`, not in this repo. It touches shared code for seven or more plugin repos.
- The release script must still abort when the stamp touches any other plugin's entry.
- `master` stays the working branch for the autopilot loop.

## Codebase Context
- **Relevant code**: `buvis/claude-plugins/scripts/validate-versions.mjs` (`entryProblem` rejects `ref`/`sha`/`path` at the line that builds `pin`; `upstreamManifest` fetches from master, then main); `scripts/release-plugin` (steps "bumping central marketplace entry", lines about 241-279); `scripts/validate-versions.test.mjs` (fake fetch records URLs); `scripts/test_release_plugin.sh`.
- **Conventions**: tests with a fake fetch and no network; release stages recorded in `RELEASE_STAGE` with a manual-recovery message for each.
- **Integration points**: the central `.claude-plugin/marketplace.json` entry, `dev/bin/release` shims in each plugin repo (unchanged).
- **Fact checked 2026-12-29**: Claude Code's marketplace docs support `ref` and `sha` on git-based plugin sources (anthropics/claude-code issue 58873 discusses both together). Not verified here: the exact update behavior of an installed plugin when `ref` moves from one tag to the next, and whether `source: "url"` honors `ref` the same as `github`. See Open Questions.

## Approach
- **Chosen**: option 1, pin the entry to the release tag.
- **Why**: the version label then names the content. It keeps the autopilot loop on master, adds no habit to each repo and no red CI. The release script already owns the entry edit, so the pin costs one field. The recorded "Ugly" of the idea (does Claude Code honor `ref`) is answered for the source type family by the docs; the rest becomes a probe.
- **Rejected alternatives**:
  - Option 2, release branches: the loop works on master today; one direct commit to master breaks the scheme with no signal.
  - Option 3, CI signal: master is red between a fix and its release, the normal state of a batch, so people learn to ignore it. It also leaves installers on unreleased content.

## Success Criteria
- After strunk's next release, the central entry contains `ref: v<new version>` and `validate-versions` passes with it.
- A commit pushed to strunk master after a release does not change what `claude plugin install strunk@...` fetches in a clean profile (probe: install, read the installed `plugin.json` and the git sha of the cache; push a no-op commit; reinstall; the sha is unchanged).
- The validator fails on a `ref` whose tag lacks `plugin.json` or has another version.
- `scripts/test_release_plugin.sh` and `validate-versions.test.mjs` pass.

## Risks
- **`ref` is ignored for `source: "url"`**: run the install probe before the release script change; if ignored, switch the entries to `source: "github"` (changes the validator's `SOURCE_URL` rule) or stop and report.
- **Installed users do not see a new release, because the label changes but the cache is keyed on the old value**: probe an update from `v0.3.0` to the next tag before rollout.
- **Release script half-done**: a tag pushed but the entry not bumped is already a recorded stage (`plugin-pushed`); the new field adds no stage.
- **Seven plugin repos on two shapes during the transition**: the validator accepts both; no flag day.

## Open Questions
- Does an installed plugin update when only `ref` changes in the entry (same version)? Probe before the PRD fixes the task order.
- Does `source: "url"` honor `ref`? Same probe.
- Should the other plugins be backfilled with `ref` at once, or only at their next release? Default in this document: next release.

## Discovery Log

### Q1: Which of the three options?
**Answer**: Decided by the agent, not asked (gate 1: reversible edit of the shared script, and all three options came from the owner's own idea). Option 1. Recorded as `Decided:` in the session report. Undo: change this document before `/create-prd`.

### Q2: Is the install size (L10) in scope?
**Answer**: Inferred from the idea's Notes: no. It is a separate source-type decision; the pin does not need it.

### Q3: Does Claude Code honor `ref`?
**Answer**: Answered by documentation search (see Codebase Context), not by the owner. The remaining part is an Open Question with a probe.
