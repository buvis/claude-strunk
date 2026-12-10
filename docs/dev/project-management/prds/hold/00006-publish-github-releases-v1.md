# Publish GitHub Releases from the release script

## Problem

`dev/bin/release` tags and pushes (v0.1.0-v0.1.3 exist on the remote) but creates no GitHub Release - the repo's Releases page shows "No releases found". Release notes live only in CHANGELOG.md, so watchers get no notification, the Releases page gives no per-version entry point, and a user deciding whether to `/plugin update` has to read the raw changelog file. The notes already exist in exactly the right shape: the script stamps a `## [X.Y.Z] - date` section per release.

## Solution

Extend `dev/bin/release` with a final step that creates a GitHub Release for the new tag, using the just-stamped CHANGELOG section as the notes body (same awk extraction pattern the preflight already uses for `[Unreleased]`). Add `gh` to the preflight tool check with an auth probe. Backfill the four existing tags once.

## Requirements

### Must have
- New `step "creating GitHub release v$VERSION"` as the last step of `dev/bin/release` (after the marketplace push, so a `gh` failure cannot strand the marketplace bump): `gh release create "v$VERSION" --verify-tag --title "v$VERSION"` with notes extracted from the new CHANGELOG section.
- Notes extraction reuses the existing awk section-extraction style; no piping to `head`/`tail`.
- Preflight gains `gh` in the required-tools loop plus a `gh auth status` check, so the script aborts before mutating anything when `gh` is missing or unauthenticated.
- One-time backfill: GitHub Releases created for v0.1.0, v0.1.1, v0.1.2, v0.1.3 with notes from their CHANGELOG sections.
- Match existing script conventions: `set -euo pipefail`, `on_error`/`step` helpers.

### Nice to have
- Success summary line includes the release URL.

## Implementation

### Module: release (GitHub Release step)
- **Location**: `dev/bin/release`
- **Responsibility**: Existing release flow; gains preflight `gh` checks and a final create-release step.
- **Exports**: CLI `dev/bin/release [patch|minor|major]`.

### Dependencies
- release: No dependencies (foundation). Independent of PRDs 00003-00005; can run in any order relative to them.

## Tasks

### Phase 0: Foundation
- [ ] Add `gh` + `gh auth status` to preflight and the create-release step to `dev/bin/release` - Acceptance: with `gh` unauthenticated the script aborts in preflight; the new step extracts the correct CHANGELOG section for an arbitrary version.
- [ ] Verify the notes extraction against the real CHANGELOG - Acceptance: extraction for v0.1.3 yields exactly its Changed section, nothing from neighboring versions. (Intent test, per testing.md.)

### Phase 1: Core
- [ ] Backfill releases for v0.1.0-v0.1.3 (depends on: Phase 0 extraction) - Acceptance: the repo's Releases page lists all four tags with their CHANGELOG notes.

## Success Criteria

- The next `dev/bin/release` run produces a GitHub Release with the correct notes, no manual step.
- All existing tags have a Release with notes matching their CHANGELOG section.
- The script aborts in preflight (before any mutation) when `gh` is absent or unauthenticated.
