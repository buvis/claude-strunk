# Project Capsule: claude-strunk

Generated: 2026-12-13

## Key Invariants

- Every skill is ONE tight `SKILL.md` file. No reference folders re-teaching language basics. What remains is rulings that override a model default or flag a real trap (README thesis).
- Skills auto-trigger from file extensions and conversation keywords. There are NO `commands/` — the plugin defines no slash commands. Any "Invoke with `/x`" instruction in a skill is a defect.
- Frontmatter `name:` must equal the skill directory name. `description:` is trigger-led (starts with "Use when", carries keywords).
- House voice: "pick a side." Lead line + opinionated rulings (often a `| Rule | Why |` table) + tight signal-only lists. No brochure prose, no "it depends."

## Architecture Decisions

- Released via `dev/bin/release [patch|minor|major]` — it bumps plugin.json, self-ref marketplace.json, and the central `buvis/claude-plugins` marketplace.json, stamps CHANGELOG, commits, tags, pushes both repos. Never bump manually. See memory [[use-release-script]].
- `apply-design-system` is the framework-agnostic counterpart to `frontend-patterns` (README frames them as a pair).

## Component Boundaries

- Skills live under `skills/`, each self-contained (now includes apply-design-system, check-python-compat, e2e-testing, frontend-patterns, python-patterns, python-testing, rust-patterns, rust-testing, web-patterns, web-performance, web-security — grew past the 8 recorded 2026-06-09; absorbed language rules via 28e378a).
- `dev/bin/release` and `dev/bin/release-checks` are the only executable surface; `dev/bin/lint-skills` (PRD 00003, in progress) will be the second.

## Active Work

### Batch 202612130934
- [x] 00003-add-release-skill-lint-v1 (2 cycles)
- [x] 00004-fix-compat-table-accuracy-v1 (2 cycles)
- [x] 00009-absorb-ponytail-essence-v1 (2 cycles)
- Hold (parked, not in active batch flow): 00006, 00007 (add-compat-verify-script, parked since last session), 00008, 00010, 00011, 00012, 00013, 00014

PRD 00009 converged at review cycle 2/2 with no unresolved CRITICAL/HIGH (3 findings, all single-voice, all discarded to the ledger) and one MEDIUM deferred: the diff ships no regression tests for the registered hook or dual-marker harvest, deferred for triage at batch end.

00004 raised `skills/check-python-compat/references/compat-table.md`'s floor from the expired 3.10 to 3.11, spanned it through 3.15 (Python 3.15.0 final shipped), and fixed the correctness defects a 2026-07-08 live audit found after PRD 00002's own doubt review was lost (Appendix S1-S5, S9 in the PRD body). Held sibling 00008 (raise compat floor to 3.11, same topic, pre-dates 00004) still needs a manual read for overlap/supersession — engram's own repo+portfolio query returned only these two PRDs for this topic, no other prior art.

Observations: PRD 00003 converged at the rework cap (cycle 2/2) with 1 HIGH + 3 MEDIUM findings deferred as cap-overflow; the HIGH (CI accepts lowercase-only skill.md while release-checks still requires SKILL.md) minted hold stub 00010-triage-r4-ci-accepts-a-lowercase-only-skill-md-v1 for triage; the 3 mediums were skipped (already covered or lower priority) — see `docs/dev/project-management/reports/202612130934-report.md` and the deferred JSON for detail.

PRD 00004 also converged at the rework cap (cycle 2/2): cycle 1 fixed 2 HIGH probe-confirmed defects (pathlib.Path.link_to/hardlink_to receiver-argument order; pty.master_open/openpty return shape) and deferred 9 single-voice content-accuracy findings to batch end; cycle 2 raised 1 HIGH (CHANGELOG/disposition table not in the same commit as the last table edit) that the rework cap recorded as a cap-overflow deferral and minted hold stub 00011-triage-the-changelog-entries-and-disposition-ta-v1 for triage.
- Hold: 00006 (publish GitHub Releases from release script), 00008 (raise compat floor to 3.11 — likely superseded/overlapping with 00004, verify now that 00004 is done), 00010 (triage stub, batch 202612130934), 00011 (triage stub, batch 202612130934).
- Since 2026-06-09: v0.2.0 released (8098d05); language rules absorbed from `.claude` rules tree (28e378a); several doc-sync fixes for web-patterns/rust/design-system trigger lists and README parity (f4f2ec3, d413dd3, 1837514, 380f14c); PRD backlog review decisions applied (aea5baa, 0683ae7); project-management meta now tracked and docs/dev/tmp gitignored (e6dd440).

Observations: repo is a pure markdown-skills plugin — zero executable code except the two dev/bin scripts, no test framework. The doubt-review coverage gate (`review_coverage.py --run-tests`) fails `EMPTY_TESTS` when changed files are marked `reviewed`, because it expects test counts for any reviewed file. For docs-only diffs here, mark changed files `n/a:<reason>` in the coverage block's `files` section (no test surface) so the gate passes honestly. Expect every PRD in this repo to hit the same gate behavior (memory `docs-only-coverage-gate`).

## Related context

- Repo and portfolio engram hits for "add a skill-lint to the release preflight and CI" return only PRD 00003 itself (this session's own PRD) and PRD 00007 (compat-verify script, same repo, unrelated preflight) — no prior art elsewhere in the portfolio. Topic queried 2026-12-13; `engram status --scope portfolio` exits 1 (stale=264/131/18/7 rows across code/prd/memory/transcripts scopes) — portfolio index is stale but the hit set is small enough that staleness doesn't change the conclusion.
- Repo and portfolio engram hits for "Raise the compat floor to 3.11 and fix the compat-table rows" (00004's title) return only 00004 itself and held sibling 00008 ("Raise the compat floor to Python 3.11") — no other prior art in the portfolio. Topic queried 2026-12-13; `engram status --scope portfolio` exits 1 (same staleness as above, unchanged since the last catchup run minutes earlier) — small hit set, staleness doesn't change the conclusion. 00008 is worth a manual read at 00004's close for overlap.

## GitHub State

- 0 open issues, 0 open PRs. No GitHub releases published via GitHub (tags exist locally through at least v0.2.0). No failing workflow runs; none visible (no CI configured yet — PRD 00003 Phase 2 adds the first workflow).

## Project Health

- Clean. No open issues/PRs, no failing CI (none exists yet). Latest local release v0.2.0.

## Project Memories

- [[use-release-script]]: release with `dev/bin/release`, never a manual version bump (leaves central marketplace stale).
