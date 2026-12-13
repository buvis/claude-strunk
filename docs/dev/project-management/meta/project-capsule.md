# Project Capsule: claude-strunk

Generated: 2026-06-09

## Key Invariants

- Every skill is ONE tight `SKILL.md` file. No reference folders re-teaching language basics. What remains is rulings that override a model default or flag a real trap (README thesis).
- Skills auto-trigger from file extensions and conversation keywords. There are NO `commands/` — the plugin defines no slash commands. Any "Invoke with `/x`" instruction in a skill is a defect.
- Frontmatter `name:` must equal the skill directory name. `description:` is trigger-led (starts with "Use when", carries keywords).
- House voice: "pick a side." Lead line + opinionated rulings (often a `| Rule | Why |` table) + tight signal-only lists. No brochure prose, no "it depends."

## Architecture Decisions

- Released via `dev/bin/release [patch|minor|major]` — it bumps plugin.json, self-ref marketplace.json, and the central `buvis/claude-plugins` marketplace.json, stamps CHANGELOG, commits, tags, pushes both repos. Never bump manually. See memory [[use-release-script]].
- `apply-design-system` is the framework-agnostic counterpart to `frontend-patterns` (README frames them as a pair).

## Component Boundaries

- 8 skills under `skills/`: python-patterns, python-testing, rust-patterns, rust-testing, frontend-patterns, e2e-testing, check-python-compat, apply-design-system. Each self-contained.

## Active Work

- Batch 202606091451 closed: 00001 (apply-design-system rewrite) and 00002 (compat-table 3.14 refresh) shipped; their PRD files were cleaned up. Both changes sit in CHANGELOG `[Unreleased]` — v0.1.4 is due but not released.
- Backlog (2026-06-09): 00003 (release skill-lint; refreshed — heading check re-specified as numbered-sibling consistency plus fence-aware scanning, stale PRD-00001 references removed), 00004 (compat-table accuracy pass), 00005 (CI lint workflow, depends on 00003), 00006 (publish GitHub Releases from release script).
- 00002's doubt review surfaced 9 FIX findings on compat-table.md, deferred to batch end. Partially addressed since (a87a921 deduped the UnionType row, fixed the annotationlib alternative; a PEP 765 row exists). PEP 758 confirmed still missing on 2026-06-09; the other findings (unsafe fallbacks, incomplete removed-API list) remain unverified. Tracked by PRD 00004.

Observations: repo is a pure markdown-skills plugin — zero executable code, no test framework. The doubt-review coverage gate (`review_coverage.py --run-tests`) fails `EMPTY_TESTS` when changed files are marked `reviewed`, because it expects test counts for any reviewed file. For docs-only diffs here, mark changed files `n/a:<reason>` in the coverage block's `files` section (no test surface) so the gate passes honestly. Expect every PRD in this repo to hit the same gate behavior.

## GitHub State

- 0 open issues, 0 open PRs. No GitHub releases published (tags exist locally: v0.1.0–v0.1.3). Remote last active 2026-05-31. No CI failures; no workflow runs visible.

## Project Health

- Clean. No open issues/PRs, no failing CI. Latest local release v0.1.3.

## Project Memories

- [[use-release-script]]: release with `dev/bin/release`, never a manual version bump (leaves central marketplace stale).
