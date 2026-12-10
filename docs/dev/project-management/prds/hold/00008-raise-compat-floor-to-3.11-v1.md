# Raise the compat floor to Python 3.11

## Problem

`skills/check-python-compat/references/compat-table.md:3` self-declares its expiry: "Python 3.10 reaches end-of-life in October 2026 and remains the correct floor until then." October 2026 is also when Python 3.15.0 lands, so on one date the plugin's ground-truth artifact goes doubly stale: the floor it teaches (3.10) becomes an EOL interpreter, and the ceiling it covers (3.14) misses the newest release. The staleness spans four surfaces: the table title and floor, the SKILL.md scope line ("works across 3.10-3.14") and its quick-ref "Fix for 3.10" column, the frontmatter description ("targeting 3.10+"), and the README trigger row ("python 3.10 compatible").

## Solution

When the date arrives, raise the floor: retitle coverage to 3.11-3.15, fold "Added in 3.11" into the baseline (deleting rows whose only trap is against a 3.10 target), add an "Added in 3.15" section from the final 3.15 What's New, and update every 3.10-referencing surface (SKILL.md, frontmatter description, README). Keep the self-expiry pattern: the new header names the next trigger (3.11 EOL, October 2027).

**Date-blocked: not actionable before October 2026** (needs 3.10 actually EOL and 3.15.0 final). Filed now so the expiry has an owner instead of staying a silent line in the table header.

## Requirements

### Must have
- Table retitled to cover Python 3.11-3.15; floor references updated throughout.
- "Added in 3.11" folded into the baseline: rows whose boundary sits at or below the new floor are deleted (their "3.10 alternative" column has no reader anymore), not relabeled. Rows that remain version boundaries inside 3.11-3.15 survive in their version sections.
- 3.15 coverage decided and executed: an "Added in 3.15" section verified against the final 3.15 What's New (not pre-release recollection), covering new modules, syntax, typing changes, and removals.
- SKILL.md updated: scope line, quick-ref table ("Fix for 3.10" column becomes "Fix for 3.11"; rows made moot by the new floor removed - `tomllib`, `datetime.UTC`, `ExceptionGroup`, `TaskGroup`, `Self` all exist on 3.11), frontmatter description retargeted to 3.11+.
- README trigger row updated ("python 3.10 compatible" becomes "python 3.11 compatible").
- Header self-expiry note updated to name the next floor event (3.11 EOL, October 2027).
- If `dev/bin/verify-compat` exists by then (PRD 00007), its interpreter matrix drops 3.10 and gains 3.15, and assertions whose boundary fell below the floor are pruned in the same change.
- CHANGELOG `[Unreleased]` Changed entry in the same commit (the supported-floor change is user-visible guidance).

### Nice to have
- A short "raising the floor" procedure note in the table header, so the 2027 repeat follows the same steps.

## Implementation

### Module: compat-table
- **Location**: `skills/check-python-compat/references/compat-table.md`
- **Responsibility**: Ground-truth table; retitled to 3.11-3.15, 3.11 section folded into baseline, 3.15 section added, self-expiry note renewed.
- **Exports**: Markdown reference table (no code).

### Module: skill surfaces
- **Location**: `skills/check-python-compat/SKILL.md`, `README.md`
- **Responsibility**: Every place the 3.10 floor leaks out of the table: scope line, quick-ref, frontmatter description, README trigger row.
- **Exports**: Markdown (no code).

### Module: verify-compat matrix (conditional)
- **Location**: `dev/bin/verify-compat`, `dev/bin/verify_compat_probes.py` (only if PRD 00007 shipped)
- **Responsibility**: Interpreter matrix and assertion set track the new 3.11-3.15 span.
- **Exports**: CLI `dev/bin/verify-compat` (interface unchanged).

### Dependencies
- **Date-blocked until October 2026**: 3.10 EOL and 3.15.0 final are the enabling events; verify both on python.org before starting.
- Logically after 00004 (the corrected rows are what get folded) and after 00007 if it ships (the matrix update rides along). No code dependencies.
- skill surfaces: depend on [compat-table] - quick-ref must match the folded table.

## Tasks

### Phase 0: Foundation
- [ ] Confirm the enabling events and gather sources: python.org shows 3.10 EOL and 3.15.0 final released; fetch the final 3.15 What's New - Acceptance: both events confirmed live and the What's New indexed, nothing from memory.

### Phase 1: Core
- [ ] Fold "Added in 3.11" into the baseline and retitle the table to 3.11-3.15 - Acceptance: no row teaches a 3.10 fallback; each deleted vs. retained row is traceable to whether its boundary lies inside the new span.
- [ ] Add the "Added in 3.15" section (depends on: Phase 0) - Acceptance: every row cites the final What's New or a PEP; the Removed section for 3.15 is covered.
- [ ] Update SKILL.md (scope line, quick-ref rows and column header, frontmatter description) and the README trigger row; renew the header self-expiry note to 3.11 EOL October 2027 - Acceptance: `rg "3\.10"` over `skills/` and `README.md` returns only historical version-boundary rows, no guidance targeting 3.10.
- [ ] If verify-compat exists: switch the matrix to 3.11-3.15, prune sub-floor assertions, run green (depends on: table changes) - Acceptance: `dev/bin/verify-compat` green on the new five interpreters, or the task is recorded N/A because 00007 has not shipped.
- [ ] Add the CHANGELOG `[Unreleased]` Changed entry - Acceptance: entry present in the same commit, names the floor change.

### Phase 2: Release
- [ ] Run `dev/bin/release minor` - Acceptance: version tagged and pushed, central marketplace bumped. Minor, not patch: the skill now tells users to support a different set of interpreters.

## Success Criteria

- The table covers 3.11-3.15; no surface in the repo instructs targeting or writing fallbacks for 3.10.
- The "Added in 3.15" section exists and is verified against the final What's New.
- The header again names its own next expiry (3.11 EOL, October 2027), keeping the 2027 raise as discoverable as this one.
- Released via `dev/bin/release` - the new floor is live in the marketplace, not just committed.
