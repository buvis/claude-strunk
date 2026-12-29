# Discovery: Decide the install channel for strunk

## Classification
Depth: comprehensive | Date: 2026-12-29
Source: `idea.md` beside this file.

## Problem
The central entry for strunk in `buvis/claude-plugins` names the repository URL with no `source.ref`. New installs can fetch unreleased commits from master under the last release's version. On 2026-12-22 the installed "0.3.0" was `bc9ddd2`, one commit after tag `v0.3.0`. A push can reach new installers before release checks and a version bump. All eight entries at `buvis/claude-plugins@899625a` use this URL source format.

## Requirements

These requirements describe option 1. The owner decision in Open Questions precedes PRD creation.

### Must have
- A release sets the target central entry's `version` to the new version and `source.ref` to `v<new version>` together. Preserve the URL and all other entries.
- If an interrupted release needs a manual central edit, the recovery instructions must specify both values.
- For a pinned entry, validate the root `.claude-plugin/plugin.json` at the named tag only. A missing tag or manifest fails validation without branch fallback.
- Keep the existing branch lookup for entries without `source.ref` during rollout.
- For both forms, require the manifest name and version to match the entry.
- Reject a `source.ref` other than the release tag for the entry's version. Continue to reject `source.sha` and `source.path`, including alongside a valid pin.
- Cover each validation rule, the release edit and manual recovery with offline regression tests.
- Roll out to strunk first through its next attended release. After verification, each other plugin gets its pin on its next release. No bulk edit.
- After verifying strunk, update invariant 7 in strunk's `AGENTS.md` and row 7 in `docs/invariants.md` to distinguish the two install paths. Retain the same-sitting release rule while direct installs follow master.

### Nice to have
- A final check in the release script that `git ls-remote --tags` shows `v<version>` before it bumps the central entry.

### Out of scope
- Options 2 (release branches) and 3 (red CI signal on master).
- Reducing the installed size of `docs/` and `dev/` (finding L10).
- Pinning by `sha`, changing source type or changing the direct `strunk@claude-strunk` install path.
- Updating users' existing installs or backfilling pins at the same version. Update probes use isolated test profiles.

## Constraints
- Shared code and tests belong in `buvis/claude-plugins`. Only the post-rollout rule and status edits belong in strunk.
- The [roadmap](../../../audit-results/evolution-roadmap-2026-12-22.md) and invariant 8 reserve publication for an attended release. A PRD can test the change offline. It cannot run a live release.
- The release script must still abort when the stamp touches any other plugin's entry.
- `master` stays the working branch for the autopilot loop.

## Codebase Context
- **Central repo** (`899625a`): `scripts/validate-versions.mjs` checks the buvis URL in `entryProblem`, rejects pins and calls `upstreamManifest` for branch lookup. `scripts/release-plugin` pushes the tag before editing `.claude-plugin/marketplace.json`. Its existing guard checks the target version and compares all other entries. This repo has no changelog at that revision.
- **Tests**: `scripts/validate-versions.test.mjs` records fetch URLs. `scripts/test_release_plugin.sh` uses temporary Git repos and checks exact recovery text. Its sample entries lack the real nested URL source.
- **Install paths**: strunk's [README](../../../../../../README.md) lists the central marketplace and a direct one. The direct marketplace uses `source: "./"`. The release shims stay unchanged.
- **Source contract**: the [Claude Code marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference#plugin-sources) lists `ref` inside the `url` source object. The [manifest reference](https://code.claude.com/docs/en/plugins/manifest-reference#metadata-precedence) gives the plugin manifest version precedence.

### Probe results, 2026-12-29
Claude Code 2.1.358, isolated profiles, local copy of the central strunk entry with its HTTPS URL unless noted. Compared `gitCommitSha` in `installed_plugins.json` with the commit behind each annotated tag.

- Fresh installs at version `0.3.0` fetched `9feb4a8` from master without a pin and `96b471f` with `source.ref: v0.3.0`. A direct install fetched `9feb4a8`.
- In a temporary Git mirror, moving master from `96b471f` to `9feb4a8` left two clean pinned installs byte-identical.
- After a marketplace refresh, a plugin update from pinned `0.2.0` (`8098d05`) reached pinned `0.3.0` (`96b471f`). The unpinned-to-pinned transition between those versions also passed with a local Git URL.
- Adding only `source.ref: v0.3.0` to an unpinned `0.3.0` entry returned `up_to_date` and kept `9feb4a8`.

## Approach
- **Recommended pending owner decision**: option 1, pin the central entry to the release tag.
- **Why**: the central install then fetches the named release. The shared release script already owns the entry edit. The autopilot loop can stay on master.
- **Other options**:
  - Option 2, release branches: the loop works on master today; one direct commit to master breaks the scheme with no signal.
  - Option 3, CI signal: master is red between a fix and its release, the normal state of a batch, so people learn to ignore it. It also leaves installers on unreleased content.

## Success Criteria
### Offline acceptance in `buvis/claude-plugins`
- `node --test scripts/validate-versions.test.mjs` passes. A mixed catalog reads the tag for pinned entries and retains branch lookup for unpinned entries. Check the requested URLs, failed tag lookups, name and version drift, mismatched pins and forbidden fields.
- `scripts/test_release_plugin.sh` passes. Starting with a real URL source shape, both first and later pins match the new version. The script refuses an edit to another entry. Recovery messages give the matching version and tag whenever a manual bump is needed.

### Attended rollout checks outside the PRD
- After strunk's next release, verify the central entry's new `version` and matching `source.ref`. Run `node scripts/validate-versions.mjs` against the central catalog.
- Run `claude plugin install strunk@buvis-plugins` in a clean profile. Compare the installed manifest version with the entry and `gitCommitSha` with the commit behind the tag. Advance master in a temporary mirror and repeat in another empty profile. Both installs must match the release.
- Refresh the test marketplace and update an isolated install from the previous version. Verify the same new tag commit and version before extending rollout or revising invariant 7.

## Risks
- **A pin alone can leave stale content installed.** Change the version with the pin. Stop rollout if either install or update returns the wrong commit.
- **Partial release.** `report_partial` currently gives version-only edits for `tagged`, `master-pushed` and `plugin-pushed`. A stale pin would point at the previous release.
- **Shared rollout.** Each release shim pulls the shared script. Coordinate the first use with strunk's attended release before other plugins use the change.
- **A tag can move.** The guarantee assumes release tags stay fixed. Direct installs still follow master.

## Open Questions
- **Owner decision before PRD**: Which install channel should the PRD cover? Pin central entries to release tags (recommended), merge release branches at release time, or keep master live and warn in CI. See Approach and [idea.md](idea.md).

## Discovery Log

### Q1: Which of the three options?
**Answer**: The discovery agent proposed option 1. [The QA log](qa-log.md) records no owner answer at discovery. The roadmap reserves this decision for the owner.

### Q2: Is the install size (L10) in scope?
**Answer**: Inferred from the idea's Notes: no. It is a separate source-type decision; the pin does not need it.

### Q3: Does Claude Code honor `ref`?
**Answer**: Yes for the tested URL source. See Probe results for the limits of same-version updates.

### Review 2026-12-29
- Install channel: open question for the user.
- Release fields: pair the new version with its nested `source.ref`. Decided by the reviewer. Why: `v0.3.0` is the old tag. Other options: show a sample bump, specify the pair in a fixture table.
- Recovery: carry both values into the manual steps and tests. Decided by the reviewer. Why: version-only edits leave a stale or absent pin. Other options: point to one recovery procedure, give a worked recovery example.
- Rollout: separate offline acceptance from the attended strunk pilot and later releases. Decided by the reviewer. Why: invariant 8 excludes publication from PRDs. Other options: cite a rollout checklist, group rollout checks under Constraints.
- Direct installs: retain the same-sitting guard for the direct path. Decided by the reviewer. Why: the local marketplace still follows master. Other options: leave invariant 7 intact with a central exception, document the distinction in a channel table.
- Install evidence: compare isolated installs and updates with the tagged commit. Decided by the reviewer. Why: two different commits reported the same version. Other options: compare installed content against tag exports, check a file that differs between revisions.
- Marketplace scope: tie the count to the checked revision. Decided by the reviewer. Why: the central file has eight URL entries and the roster can change. Other options: omit the count, link the catalog at that revision.
