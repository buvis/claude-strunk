# Add a skill-lint to the release preflight and CI

## Problem

The product is the skill files, yet nothing validates them. `dev/bin/release-checks` checks only that each skill dir has a `SKILL.md` (`dev/bin/release-checks:6-8`). It would not catch a `name:` that drifts from its directory, an over-long or non-trigger-led description, a dead `references/` link, or a broken heading hierarchy - the exact class of defect that shipped in `apply-design-system` (`## Mode 1` with siblings `### Mode 2` and `### Mode 3`). A bad skill currently reaches the marketplace with no automated guard. The release preflight alone is not enough: the README documents a direct-install path (`/plugin marketplace add buvis/claude-strunk`) that serves master, not tags, so a broken skill committed to master ships to those users immediately, release or no release. The manifests are also unguarded - nothing checks that `.claude-plugin/plugin.json` and the self-ref `marketplace.json` parse and agree on the version. (This PRD absorbs former PRD 00005.)

## Solution

Add a standalone `dev/bin/lint-skills` script (bash plus jq, matching the existing release tooling) that validates every skill, and call it from the release preflight so a release aborts on any violation. Keep it independently runnable for local checks. Then wire the same script plus manifest checks into a GitHub Actions workflow that runs on every push to master and every pull request, so master itself is guarded, not just the release path.

## Requirements

### Must have
- New `dev/bin/lint-skills` script that exits non-zero on any violation and prints one clear message per failure (file plus what is wrong).
- Per-skill checks:
  - frontmatter `name` equals the skill's directory name.
  - exactly one `SKILL.md` in the skill dir.
  - description is present, starts with a trigger-led phrase ("Use when"), and is within the convention budget (<= 250 chars).
  - heading hierarchy is sound, two rules: (a) no skipped levels (`##` jumping straight to `####`); (b) numbered siblings sit at one level - headings sharing a textual prefix plus sequence number (`Mode 1`/`Mode 2`, `Step 1`/`Step 2`, `1.`/`2.`) must all use the same level. Rule (b) is what catches the bug that shipped in `apply-design-system` (`## Mode 1` vs `### Mode 2`); a plain no-skip check passes that file because `##` to `###` is a legal +1 increment.
  - heading detection ignores `#` lines inside fenced code blocks - `skills/python-patterns/SKILL.md:30-43` has Python comments at column 0 that a naive `^#` scan miscounts as headings.
  - every backticked token or markdown link target that starts with `references/`, `scripts/` or `assets/` resolves relative to the skill dir.
- `dev/bin/release-checks` calls `dev/bin/lint-skills` after its SKILL.md loop.
- Match the existing `release` script conventions: `set -euo pipefail`, no piping to `head`/`tail`.

### Nice to have
- A summary line on success ("N skills, 0 violations").
- Flag any slash-command invocation instruction (`/skill-name`) inside a SKILL.md - the plugin ships no `commands/`, so such an instruction is always a defect (it was another of the three `apply-design-system` defects).

## Implementation

### Module: lint-skills
- **Location**: `dev/bin/lint-skills`
- **Responsibility**: Validate every `skills/*/SKILL.md` against structural and frontmatter rules; exit non-zero with messages on failure.
- **Exports**: CLI `dev/bin/lint-skills [skills-root]` (default `skills`; scans `<skills-root>/*/`).

### Module: release (preflight wiring)
- **Location**: `dev/bin/release-checks`
- **Responsibility**: Existing pre-release checks, run by the shared release script; gains a call to `lint-skills`.
- **Exports**: Script `dev/bin/release-checks` (no args; run from the repo root).

### Dependencies
- lint-skills: No dependencies (foundation). Built first.
- release: Depends on [lint-skills] - calls it in preflight.

## Tasks

### Phase 0: Foundation
- [ ] Write `dev/bin/lint-skills` with the five checks, matching `release` style - Acceptance: running it prints per-skill results and exits non-zero when any check fails.
- [ ] Prove the heading check catches the real bug - Acceptance: extract the pre-rewrite file (`git show v0.1.3:skills/apply-design-system/SKILL.md`, the rewrite shipped in 684006e) into a temp skills root (`<tmp>/skills/apply-design-system/SKILL.md`) and confirm `dev/bin/lint-skills <tmp>/skills` reports the Mode 1 vs Mode 2/3 sibling-level violation; confirm the current `python-patterns` produces no false positive from its code-fence comments. (Intent test, per testing.md.)
- [ ] Stage the file with `git add --chmod=+x dev/bin/lint-skills` - Acceptance: `git ls-files -s dev/bin/lint-skills` shows mode 100755.

### Phase 1: Integration
- [ ] Add a call to `dev/bin/lint-skills` in `dev/bin/release-checks`, after its SKILL.md loop - Acceptance: a deliberately broken skill makes `dev/bin/release-checks` exit non-zero.
- [ ] Run `dev/bin/lint-skills` against the full current skill set - Acceptance: every directory under `skills/` passes (11 on 2026-12-10) (PRD 00001 shipped its fixes; a 2026-06-09 audit found name, description length, trigger prefix, references, and headings all clean).

### Phase 2: CI (absorbed from former PRD 00005)
- [ ] Write `.github/workflows/lint.yml` triggered on push to master and on pull_request; it runs `dev/bin/lint-skills` and validates both manifests (`jq empty`) and that `plugin.json` `.version` equals `marketplace.json` `.plugins[0].version`. No third-party actions beyond `actions/checkout`; no secrets (depends on: Phase 0) - Acceptance: `.github/workflows/lint.yml` exists, and rg finds push, pull_request, `dev/bin/lint-skills`, `jq empty` and `.plugins[0].version` in it. Nice-to-have: a `shellcheck` step over `dev/bin/*`.
- [ ] Prove the gate fails on a real defect (depends on: previous) - Acceptance: the commands the workflow runs exit non-zero against a fixture skill with a mismatched `name:` (`dev/bin/lint-skills <tmp>/skills`, where `<tmp>/skills/<dir>/SKILL.md` names a different skill). (Intent test, per testing.md.)
- [ ] Prove the version-consistency check (depends on: previous) - Acceptance: the workflow's version comparison, pointed at a fixture `plugin.json`/`marketplace.json` pair under `<tmp>` with `plugin.json` bumped and `marketplace.json` untouched, exits non-zero.

## Success Criteria

- A skill with a mismatched `name`, dead reference, over-long description, or broken heading hierarchy (level skip or numbered-sibling mismatch) fails the release preflight.
- `lint-skills` runs standalone in under a second with no external services.
- The defect class that shipped in `apply-design-system` can no longer reach the marketplace.
- Every push to master and every PR runs the lint plus manifest checks; a defective skill or a drifted manifest version turns the run red, so the direct-install (master) path can no longer serve a skill the preflight would reject.
