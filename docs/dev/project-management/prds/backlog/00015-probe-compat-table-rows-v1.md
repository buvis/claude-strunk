---
default_model: opus
model_tier_rationale: invents the row-identity predicate and the exemption contract that PRD 00032 consumes
---

# Probe every compat-table row

Source: `docs/dev/project-management/intake/processed/00015-probe-every-compat-row/discovery.md`. Part 1 of 2. Part 2 is PRD 00032 (alternatives).

## Overview

### Problem Statement
`dev/bin/verify-compat` checks a claim only when an assertion names its backticked subject. A table row with no probe can be deleted or moved and the gate stays green. Baseline at `9feb4a8` (2026-12-29): 83 data rows, 37 matched by an exact first-cell subject, 46 unmatched; 19 PEP 594 modules in prose, 3 matched, 16 unmatched. A trial deletion of each item in a fresh copy, checked with `--check-table-only --table`, missed 47 rows and 16 modules. The two `annotationlib` rows share one assertion, so deleting either one passes. This leaves invariant 1 in `AGENTS.md` partly enforced.

### Target Users
The owner at release time: `dev/bin/release-checks` must fail when a compat-table row has neither a probe nor a reasoned exemption.

### Success Metrics
- `dev/tests/sweep-compat-table.test.sh` exits 0: it deletes one data row or one PEP 594 module per copy (both `annotationlib` rows separately), and `--check-table-only --table <copy>` fails every time.
- `dev/tests/verify-compat-table-crosscheck.test.sh` exits 0 with the new cases below, and each new bug case fails against the gate at `9feb4a8`.
- Last phase only: `dev/bin/verify-compat` and `dev/bin/release-checks` exit 0.

## Functional Decomposition

### Capability: Item identity and coverage check
Every data row and every PEP 594 module is an item with a stable key. The gate compares the items the table holds with the items the manifest expects, in both directions.

#### Feature: Table item parser
- **Description**: List the items of a compat table.
- **Inputs**: the table text.
- **Outputs**: ordered `(section, label)` pairs. `section` is the `##` heading text up to its first ` (`, then ` / `, then the `###` heading text. `label` is the first cell, stripped. A data row is a `|` line after a header row and its `|---` separator line, up to the first non-`|` line. Cells split on `|` not preceded by a backslash. PEP 594 modules use section `Removed in 3.13 / PEP 594` and one label per backticked token in the paragraph that starts `PEP 594 "dead battery" modules:`.
- **Behavior**: header and separator rows are never items. The first line of the `lib2to3` paragraph is not an item.

#### Feature: Row coverage check
- **Description**: Fail when an item is unaccounted for, or an account has no item.
- **Inputs**: items from the parser, `ASSERTIONS` (each with a `rows` list), `EXEMPT_ITEMS`.
- **Outputs**: one `TABLE MISMATCH: row[<section>|<label>]: <reason>` line per error.
- **Behavior**: an item is probed when some assertion lists it in `rows` and that assertion's `subject` is a backticked token in the first cell, or equals the whole label for a plain-text row. Errors: a table item that is neither probed nor exempt; a `rows` or `EXEMPT_ITEMS` entry whose item is not in the table; an item both probed and exempt (stale exemption); an exemption with a blank reason or a reason of more than one line. Existing subject and boundary checks stay as they are.

### Capability: Probes and exemptions
#### Feature: Probes for reachable rows
- **Description**: One probe per reachable unmatched item, each checked on both sides of the boundary the table states.
- **Inputs**: the 46 unmatched rows and 16 unmatched modules from the baseline.
- **Outputs**: new `ASSERTIONS` entries whose `rows` name every row they cover (guess). Every existing assertion also gets `rows`, so the `annotationlib` assertion lists both of its rows.
- **Behavior**: a boundary comes from the table heading through the existing `_parse_compat_table_boundaries`. Plain probes (compile, hasattr, importable) cover syntax rows, removed names and modules. The deprecation rows are probed by the warning the call raises on 3.12 and later, and by its absence on 3.11. A module that a uv build can lack (`msilib`, `nis`, `ossaudiodev`, `spwd` on the review Mac) is exempt: local absence cannot prove removal.

#### Feature: Exemptions
- **Description**: One dict `EXEMPT_ITEMS` next to `ASSERTIONS`, keyed by `(section, label)`, value a one-line reason.
- **Inputs**: items that no probe can reach.
- **Outputs**: reasons. Exempt: the 12 Behavioral rows (behavior is out of scope; the reason says so), any row whose only evidence is documentation (for example a deprecation that raises no runtime warning, if the recheck confirms it), and the four platform-dependent modules.
- **Behavior**: premise: each exemption rests on a fact about the interpreter. At execution, run the command that shows the fact and put its result in the reason. If a probe turns out to reach the item, write the probe and drop the exemption. A failed premise means do not exempt.

### Capability: Evidence
#### Feature: Baseline record
- **Description**: Recount the baseline at the start and write it down.
- **Inputs**: the table and `dev/bin/verify_compat_probes.py` at the current HEAD.
- **Outputs**: `docs/dev/project-management/audit-results/compat-row-coverage-baseline.md` with the revision, the counts by unit (rows, modules; matched, unmatched; missed deletions), and which unmatched items need a probe and which no probe can reach.
- **Behavior**: premise: the numbers above hold at `9feb4a8`. If the recount differs, record the new numbers and go on. Never edit the table to make the counts match.

#### Feature: Sweep
- **Description**: A one-time acceptance script, not run by the release path.
- **Inputs**: the real table, `--list-items`.
- **Outputs**: exit 0 when every single-item deletion fails the table-only check.
- **Behavior**: a deleted exempt item fails because its entry is stale. A deleted item that was probed fails because its `rows` entry has no item.

## Structural Decomposition

### Repository Structure

```
dev/
├── bin/
│   └── verify_compat_probes.py                       # Maps to: all capabilities
└── tests/
    ├── verify-compat-table-crosscheck.test.sh        # Maps to: Row coverage check
    ├── verify-compat-probes.test.sh                  # Maps to: Probes for reachable rows
    └── sweep-compat-table.test.sh                    # Maps to: Sweep
docs/
├── invariants.md                                     # Maps to: Success Metrics (row 1)
└── dev/project-management/audit-results/
    └── compat-row-coverage-baseline.md               # Maps to: Baseline record
```

### Module: compat probes
- **Location**: `dev/bin/verify_compat_probes.py`
- **Maps to capability**: Item identity and coverage check; Probes and exemptions
- **Responsibility**: parse items, check coverage, hold probes and exemptions.
- **New symbols**: `parse_table_items`, `validate_row_coverage`, `validate_exemptions`, `EXEMPT_ITEMS`, `--list-items`
- **Exports**:
  - `parse_table_items(table_text)` - the `(section, label)` list.
  - `validate_row_coverage(assertions, exempt, table_path)` - error lines, empty when consistent.
  - `validate_exemptions(exempt, items)` - error lines for a blank, multi-line or stale reason, or a missing item.
  - CLI flag `--list-items`: print one `section<TAB>label` per line, exit 0.

### Module: regression tests
- **Location**: `dev/tests/verify-compat-table-crosscheck.test.sh`, `dev/tests/verify-compat-probes.test.sh`, `dev/tests/sweep-compat-table.test.sh`
- **Maps to capability**: Row coverage check; Sweep
- **Responsibility**: falsify each new rule against a copy of the table passed with `--table`. Keep the existing heading, interpreter and unknown-flag cases effective.
- **Exports**: scripts that exit non-zero on failure.

### Module: evidence records
- **Location**: `docs/dev/project-management/audit-results/compat-row-coverage-baseline.md`, `docs/invariants.md`
- **Maps to capability**: Evidence
- **Responsibility**: record the baseline, list the checked exemption facts for the attended skill stamp, and update invariant 1.
- **Exports**: none.

## Dependency Graph

### Foundation Layer (Phase 0)
No dependencies - built first.

- **evidence records (baseline)**: counts and the probe or exempt split.
- **compat probes (parser)**: `parse_table_items` and `--list-items`.

### Core Layer (Phase 1)
- **compat probes (coverage, probes, exemptions)**: Depends on [evidence records (baseline), compat probes (parser)]

### Integration Layer (Phase 2)
- **regression tests**: Depends on [compat probes (coverage, probes, exemptions)]
- **evidence records (closeout)**: Depends on [regression tests]

## Implementation Phases

### Phase 0: Foundation
**Goal**: know the numbers and list the items.

**Tasks**:
- [ ] Write the baseline record (no deps) - Acceptance: `rg -c "^\| (Markdown data rows|PEP 594 modules)" docs/dev/project-management/audit-results/compat-row-coverage-baseline.md` prints 2, and the file names the revision measured before the first edit.
- [ ] Add `parse_table_items` and `--list-items` (no deps) - Acceptance: `python3 dev/bin/verify_compat_probes.py --list-items` prints 102 lines on the table at `9feb4a8` (83 rows plus 19 modules; if the recount in the baseline differs, that sum), and `dev/tests/verify-compat-table-crosscheck.test.sh` still exits 0.

**Exit Criteria**: the baseline file exists and the item list matches its counts.

### Phase 1: Core
**Goal**: every item is probed or exempt, and the gate enforces it.

**Tasks**:
- [ ] Add `rows` to the existing assertions and `validate_row_coverage` with the error rules above. Add the unprobed-row regression in the same task (depends on: Phase 0) - Acceptance: a case in `dev/tests/verify-compat-table-crosscheck.test.sh` adds one unprobed row to a table copy and sees `TABLE MISMATCH: row[` named for it. Run the new case against the old gate and the completed Phase 1 gate.
- [ ] Add probes for each reachable unmatched item (depends on: Phase 0) - Acceptance: `uv run --python 3.11 --no-project dev/bin/verify_compat_probes.py` and the same on 3.15 with `--with typing_extensions==4.16.0` print no `FAIL`.
- [ ] Add `EXEMPT_ITEMS` and `validate_exemptions`; wire both checks into the main block before the `--check-table-only` exit (depends on: Phase 0) - Acceptance: `python3 dev/bin/verify_compat_probes.py --check-table-only` exits 0 on the real table.

**Exit Criteria**: the real table passes table-only on the host and the matrix prints no `FAIL` on 3.11 and 3.15.

### Phase 2: Integration
**Goal**: regression tests, the sweep, and the invariants row.

**Tasks**:
- [ ] Add crosscheck cases (depends on: Phase 1) - Acceptance: `dev/tests/verify-compat-table-crosscheck.test.sh` exits 0. The new cases: a row deleted that no longer has a longer-name match; either `annotationlib` row deleted alone; an added row with no probe and no exemption; a stale exemption; a blank reason; a two-line reason; a module deleted from the PEP 594 list; a row moved to another `###` section. Each case names its claim.
- [ ] Repoint the hardcoded boundary case in `dev/tests/verify-compat-probes.test.sh` only if it breaks (depends on: Phase 1) - Premise: `rg -c "boundary" dev/tests/verify-compat-probes.test.sh` is recorded first. Acceptance: `dev/tests/verify-compat-probes.test.sh` exits 0 with the same number of falsifying cases, never fewer.
- [ ] Add `dev/tests/sweep-compat-table.test.sh` and run it once (depends on: Phase 1) - Acceptance: it exits 0.
- [ ] Update `docs/invariants.md` row 1 (depends on: the three tasks above) - Edit only the probe count (the number of `ASSERTIONS` entries, measured with `python3 -c`) and replace `Compat rows with no probe: intake 00015.` with `Compat alternatives with no probe: PRD 00032.` Acceptance: `rg -c "PRD 00032" docs/invariants.md` prints 1.
- [ ] Record evidence for the attended skill stamp (depends on: Phase 1) - Acceptance: the baseline record lists every exempt fact with its evidence and check date under `## Exemption evidence`. The worktree plan places the `facts checked` edit in `skills/check-python-compat/SKILL.md` with the attended release.

**Exit Criteria**: `dev/bin/verify-compat` and `dev/bin/release-checks` exit 0, and `git diff --stat origin/master -- skills .claude-plugin hooks` is empty. No release is needed: the change is gate-only.

## Test Strategy

### Critical Scenarios
- **Happy path**: the unchanged table → `--check-table-only` exits 0.
- **Edge case**: `annotationlib` row deleted from `New modules`, then from `Typing additions` → each fails and names its own row.
- **Error case**: an exemption for a probed row → fails as stale; a row added with no entry → fails naming the row.

## Risks

- **False coverage**: three first cells have no backticks, and a first-token key merges the `annotationlib` rows. Mitigation: the key is `(section, label)`; the crosscheck cases above cover both.
- **False exemptions**: a platform gap is not a removal. Mitigation: the premise rule on each exemption, and the stale-exemption error when a probe later reaches the item.
- **Runtime**: Mitigation: no sweep in the release path; compare `time dev/bin/verify-compat` with the baseline run once.
