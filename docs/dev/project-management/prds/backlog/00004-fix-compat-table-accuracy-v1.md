# Fix remaining compat-table correctness findings

## Problem

PRD 00002's doubt review surfaced 9 FIX correctness findings on `skills/check-python-compat/references/compat-table.md` and deferred them to batch end (>5 findings). The batch closed without that review. Some were fixed since (a87a921 deduped the `UnionType` row and corrected the `annotationlib` alternative; a PEP 765 row exists), but PEP 758 is confirmed absent as of 2026-06-09 (`grep 758` returns nothing), and the rest of the findings (mischaracterized rows, alternatives that do not actually work on the stated floor version, incomplete removed-API list) were never verified. The original findings report was lost when autopilot state was cleaned; only the capsule summary survives. This table is the plugin's one lookup-table artifact and the skill instructs Claude to treat it as ground truth, so every wrong row propagates directly into user codebases.

## Solution

Re-verify the table row by row against the official CPython "What's New" pages for 3.10-3.14 and the cited PEPs, instead of hunting for the lost findings report. Start from the reconstructed findings list in the Appendix (a 2026-07-08 live audit against CPython 3.10.20-3.14.4): verify each finding rather than re-deriving it, then sweep the remaining rows. Fix every wrong or missing row. Scope stays 3.10-3.14; Python 3.15 is pre-release and out of scope.

## Requirements

### Must have
- A PEP 758 row: unparenthesized multi-exception `except ValueError, TypeError:` is legal on 3.14+, `SyntaxError` on <= 3.13 - the trap is code written on 3.14 breaking older targets.
- Every existing row checked against the official What's New page for its version (and the PEP text where one is cited); wrong claims corrected, not softened.
- Every entry in an "alternative"/fallback column actually works on the table's floor version (3.10). Remove or fix any that import a module or use syntax newer than the row claims to support.
- Removed-API coverage verified complete for 3.12-3.14 against the What's New "Removed" sections (including the PEP 594 dead-battery removals); missing removals added.
- The PEP 765 row's characterization verified against PEP 765 / the 3.14 What's New; reworded if the doubt review's "mischaracterized" call still holds.
- An "Added in 3.13" section (currently absent - the table jumps 3.12 straight to 3.14): `typing.TypeIs`, `typing.ReadOnly`, PEP 696 TypeVar defaults, `copy.replace()`. These pass the check today while breaking on <=3.12.
- `skills/check-python-compat/SKILL.md` corrected in the same pass: the quick-reference row (line 39) attributing the `isinstance(list[X], type)` flip to 3.12+ (the flip is 3.11: True on 3.10, False on 3.11+), and the `tomllib` quick-fix (line 36) `try: import tomllib except: import tomli` (invalid one-line syntax plus bare except; replace with the table's own correct guarded-import pattern).
- Freshness stamp updated to the audit date.
- CHANGELOG `[Unreleased]` Fixed entry in the same commit.

### Nice to have
- A one-line note in the table header naming the sources checked, so the next audit knows the baseline.

## Implementation

### Module: compat-table
- **Location**: `skills/check-python-compat/references/compat-table.md`
- **Responsibility**: Version-compatibility ground truth for Python 3.10-3.14; consulted by the `check-python-compat` skill.
- **Exports**: Markdown reference table (no code).

### Module: skill quick-reference
- **Location**: `skills/check-python-compat/SKILL.md`
- **Responsibility**: The skill's "Quick reference - most common traps" table and quick-fix column; repeats two of the table's errors (isinstance version at line 39, invalid tomllib fallback at line 36) and must stay consistent with the corrected table.
- **Exports**: Markdown skill file (no code).

### Dependencies
- compat-table: No dependencies (foundation). Docs-only change.
- skill quick-reference: Depends on [compat-table] - quick-ref rows must match the corrected table.

## Tasks

### Phase 0: Foundation
- [ ] Gather sources: official What's New for 3.10, 3.11, 3.12, 3.13, 3.14, plus PEP 758, PEP 765, PEP 696, PEP 594 - Acceptance: each source fetched and indexed, not recalled from memory.

### Phase 1: Core
- [ ] Verify and fix every row against the sources, starting from the Appendix findings; add the PEP 758 row; add the "Added in 3.13" section; complete the removed-API list (depends on: Phase 0) - Acceptance: a diff where every changed row can be traced to a specific source section; `grep 758` hits the table; the table no longer jumps 3.12 to 3.14.
- [ ] Fix the SKILL.md quick-reference: isinstance flip version (3.11, not 3.12) and the tomllib fallback snippet (depends on: row fixes) - Acceptance: no SKILL.md claim contradicts the corrected table; the tomllib fix is valid Python with no bare except.
- [ ] Update the freshness stamp and add the CHANGELOG Fixed entry (depends on: Phase 1 row fixes) - Acceptance: stamp shows the audit date; CHANGELOG entry is in the same commit.

### Phase 2: Release
- [ ] Run `dev/bin/release patch` (depends on: Phase 1) - Acceptance: v0.1.4 tagged and pushed, CHANGELOG `[Unreleased]` stamped (this fix plus the two batch entries already waiting there), central marketplace bumped by the script. Do NOT skip or defer: the 00001/00002 batch work is sitting unreleased and this PRD is the trigger to ship it. Preflight needs a clean tree and `../claude-plugins` cloned.

## Success Criteria

- PEP 758 is in the table with the correct version boundary and trap direction.
- No row contradicts the official What's New pages for 3.10-3.14.
- Every alternative/fallback runs on the stated floor version.
- The removed-API list matches the What's New "Removed" sections for 3.12-3.14.
- An "Added in 3.13" section exists covering `typing.TypeIs`, `typing.ReadOnly`, PEP 696 defaults, and `copy.replace()`.
- The SKILL.md quick-reference contradicts nothing in the corrected table; its tomllib fallback is valid Python.
- v0.1.4 is released via `dev/bin/release` - corrected table live in the marketplace, not just committed.

## Appendix: Reconstructed findings (2026-07-08 audit)

The lost 00002 findings were reconstructed by a live audit against CPython 3.10.20-3.14.4 on 2026-07-08. The work session verifies this list against sources instead of re-deriving it. Line numbers are as of the audit date.

| # | Sev | Finding | Evidence | This PRD |
|---|-----|---------|----------|----------|
| S1 | HIGH | `isinstance(x, list[int])` flip attributed to 3.12; the flip is actually 3.11 (3.10 True, 3.11 False). Skill tells Claude a 3.11 break won't bite until 3.12. | live 3.10.20/3.11.15; `skills/check-python-compat/references/compat-table.md:85-87`, `skills/check-python-compat/SKILL.md:39` | yes |
| S2 | HIGH | PEP 758 row missing: unparenthesized `except A, B:` compiles on 3.14, SyntaxError on 3.13. Exact trap class the skill exists for. | live 3.13.13/3.14.4 | yes |
| S3 | HIGH | No "Added in 3.13" section at all - table jumps 3.12 to 3.14. `typing.TypeIs`/`ReadOnly`, PEP 696 defaults, `copy.replace()` pass the check while breaking on <=3.12. | live 3.12/3.13; `skills/check-python-compat/references/compat-table.md:100,141` | yes |
| S4 | MED | Int-str digit-limit row claims 3.10 "works"; 3.10.20 raises (backported since 3.10.7, 2022). Actively inverted. | live 3.10.20; `skills/check-python-compat/references/compat-table.md:43` | yes |
| S5 | MED | `LiteralString` 3.10 alternative says "not available"; `typing_extensions.LiteralString` imports fine on 3.10. | live; `skills/check-python-compat/references/compat-table.md:34` | yes |
| S6 | MED | pytest async-no-marker described as "silently not collected"; pytest >=8.4 (2025-06) fails it instead. | pytest 8.4.0 changelog; `skills/python-testing/SKILL.md:35` | no - python-testing skill, separate work |
| S7 | MED | Blanket coverage mandates ("target 80%", "80/90/100") contradict global `rules/testing.md` ("no blanket coverage target"). | `python-testing:8`, `rust-testing:8` | no - separate work |
| S8 | LOW | `.serena/` untracked, not in `.gitignore`. | `git status` | no - fixed directly, not PRD-worthy |
| S9 | LOW | check-python-compat quick-fix tomllib/tomli fallback is invalid syntax plus bare except, contradicts the table's own correct pattern. | `skills/check-python-compat/SKILL.md:36` | yes |
