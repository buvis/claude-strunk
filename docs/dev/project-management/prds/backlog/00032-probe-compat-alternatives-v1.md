---
eligibility: test -f docs/dev/project-management/prds/done/00015-probe-compat-table-rows-v1.md # link-ok: 00015 moves here on integration
default_model: opus
model_tier_rationale: invents the alternative manifest contract and the version-mark check, both consumed by the release gate
---

# Probe the compat-table alternatives

Source: `docs/dev/project-management/intake/processed/00015-probe-every-compat-row/discovery.md`. Part 2 of 2. It needs PRD 00015 (row identity, `EXEMPT_ITEMS`, `--list-items`) in `prds/done/`. (unverified library claim)

## Overview

### Problem Statement
The Alternative column of `skills/check-python-compat/references/compat-table.md` is not probed. Four alternatives did not work on the 3.11 floor until the triage fixed them by hand: `shutil.rmtree(onexc=)`, `calendar.JANUARY`, `sys.last_exc`, `datetime.fromtimestamp(ts, tz=UTC)`. The gate accepts all four regressions today. A changed or dropped choice in any Alternative cell passes as long as the feature row and its old probe pass.

### Target Users
The owner at release time. The gate must fail when an alternative that the skill tells a model to write does not work on the floor.

### Success Metrics
- Each of these edits to a table copy fails `--check-table-only --table <copy>` with the affected row named: remove `3.12+ only` from the `onexc`, `calendar.JANUARY` or `sys.last_exc` cell; drop `ts` from `datetime.fromtimestamp(ts, tz=UTC)`; change one mark to `3.13+ only`.
- `dev/tests/verify-compat-table-crosscheck.test.sh` exits 0 with the new cases, and each new bug case fails against the gate at the commit before this PRD.
- Last phase only: `dev/bin/verify-compat` and `dev/bin/release-checks` exit 0.

## Functional Decomposition

### Capability: Alternative manifest
#### Feature: Alternative extraction
- **Description**: List the code choices of every Alternative cell.
- **Inputs**: the table text and the item parser from PRD 00015.
- **Outputs**: per item, the ordered backticked spans of each column whose header ends in `alternative` (case-insensitive: `Alternative`, `3.11 alternative`, `pre-3.13 alternative`). Bind a `3.N+ only` mark to the span immediately before the parenthesis that begins with the mark. The later fallback spans are unmarked. A mark with no matching span is an error. The Behavioral tables keep their PRD 00015 exemptions. Cells split on unescaped `|`; `\|` inside a span is one pipe.
- **Behavior**: nothing in the Markdown is executed.

#### Feature: Manifest check
- **Description**: `ALTERNATIVES` sits next to `ASSERTIONS`. Each entry names an item, the exact span list, and one kind per span: `attr` (dotted name), `module`, `syntax` (source to compile), `custom` (a probe function), or exempt (reason, one line).
- **Inputs**: extracted spans, `ALTERNATIVES`.
- **Outputs**: `TABLE MISMATCH: alt[<section>|<label>]: <reason>` lines (guess).
- **Behavior**: errors for a span in the table that the manifest lacks, a manifest span absent from the cell, a changed span, a changed mark (the manifest min must equal the mark; no mark means min is none), and a row exemption that does not cover alternatives (a row exemption never excuses a checkable alternative). A placeholder such as `gen.throw(exception)` is `custom` or exempt with a reason, never executed from text.

### Capability: Runtime evidence
#### Feature: Floor and boundary runs
- **Description**: In the matrix, every unmarked alternative works on the floor and a marked one fails below its minimum and works from it.
- **Inputs**: `ALTERNATIVES`, `sys.version_info`.
- **Outputs**: `FAIL alt:<id> (pyX.Y): <reason>` lines in the existing format, and `<id>: ok` lines.
- **Behavior**: on a version below min, the probe must fail with the expected exception type (`AttributeError`, `TypeError` or `SyntaxError`, set per entry), and an unrelated exception fails the check. From min it must pass. The `tarfile` `filter` limit (3.11.4) is a patch limit: probe by signature on 3.11, with min none. The four cases: `onexc` by inspect.signature on `shutil.rmtree`; `calendar.JANUARY` by the existing calendar probe; `sys.last_exc` in an isolated interactive child interpreter (`python -i -I`, stdin raises `ValueError`, then prints `hasattr(sys, "last_exc")`), because `hasattr` alone is false before an exception; `datetime.fromtimestamp(0, tz=UTC)` called with a real timestamp.
- **Premise**: this PRD assumes every unmarked alternative works on 3.11 as the table reads. If a probe shows one that fails, stop the PRD and report the row: fixing the table is a `skills/` change and needs an attended release (invariants 7 and 8). Third-party names that the matrix lacks (`setuptools`, `aiosmtpd`, `zstandard`) are exempt with a reason. `typing_extensions` is `module`/`attr`: the matrix pins it, table-only mode has none, so the runtime kinds run only in the matrix.

## Structural Decomposition

### Repository Structure

```
dev/
├── bin/
│   ├── verify_compat_probes.py                       # Maps to: all capabilities
│   └── verify-compat                                 # Maps to: Floor and boundary runs (unchanged unless the matrix call needs a flag)
└── tests/
    └── verify-compat-table-crosscheck.test.sh        # Maps to: Manifest check
docs/
└── invariants.md                                     # Maps to: Success Metrics
```

### Module: alternative probes
- **Location**: `dev/bin/verify_compat_probes.py`
- **Maps to capability**: Alternative manifest; Runtime evidence
- **Responsibility**: extract spans, hold the manifest, check text against it, run it in the matrix.
- **New symbols**: `parse_alternative_cells`, `validate_alternatives`, `ALTERNATIVES`, `_signature_probe`, `_last_exc_probe`
- **Exports**:
  - `parse_alternative_cells(table_text)` - `{(section, label): [(span, mark_or_None), ...]}`.
  - `validate_alternatives(alternatives, table_path)` - error lines.
  - `ALTERNATIVES` - the manifest.

### Module: regression tests
- **Location**: `dev/tests/verify-compat-table-crosscheck.test.sh`
- **Maps to capability**: Manifest check
- **Responsibility**: falsify each rule against a table copy passed with `--table`.
- **Exports**: a script that exits non-zero on failure.

### Module: release verification
- **Location**: `dev/bin/verify-compat`, `docs/invariants.md`
- **Maps to capability**: Runtime evidence
- **Responsibility**: retain the five-interpreter matrix and report alternative coverage in invariant 1.
- **Exports**: the existing matrix command.

## Dependency Graph

### Foundation Layer (Phase 0)
No dependencies in this PRD; PRD 00015 is a precondition (eligibility).

- **alternative probes (extraction)**: `parse_alternative_cells`.

### Core Layer (Phase 1)
- **alternative probes (manifest, check, runs)**: Depends on [alternative probes (extraction)]

### Integration Layer (Phase 2)
- **regression tests**: Depends on [alternative probes (manifest, check, runs)]
- **release verification**: Depends on [regression tests]

## Implementation Phases

### Phase 0: Foundation
**Goal**: read the column.

**Tasks**:
- [ ] Add `parse_alternative_cells` (no deps) - Acceptance: a test in `dev/tests/verify-compat-table-crosscheck.test.sh` extracts `shutil.rmtree(onexc=...)` with mark 3.12 and `onerror=` with no mark from the same cell, and reads `bytes \| bytearray` as one span.

**Exit Criteria**: extraction covers every table with an alternative column.

### Phase 1: Core
**Goal**: the manifest, the text check and the runs.

**Tasks**:
- [ ] Add `ALTERNATIVES` for every extracted span, grouped by `##` section, and wire `validate_alternatives` into the main block together (depends on: Phase 0) - Acceptance: `python3 dev/bin/verify_compat_probes.py --check-table-only` exits 0, and a copy with one span changed exits 1.
- [ ] Add the matrix runs and the four special probes (depends on: manifest and validation) - Acceptance: `uv run --python 3.11 --no-project --with typing_extensions==4.16.0 dev/bin/verify_compat_probes.py` and the same on 3.12 and 3.15 exit 0 and print no `FAIL`.

**Exit Criteria**: the real table passes table-only and the matrix prints no `FAIL` on 3.11, 3.12 and 3.15.

### Phase 2: Integration
**Goal**: regression cases and the invariants row.

**Tasks**:
- [ ] Add crosscheck cases (depends on: Phase 1) - Acceptance: `dev/tests/verify-compat-table-crosscheck.test.sh` exits 0. Cases: the three mark removals; `ts` dropped; a mark moved to `3.13+ only`; a changed span with the feature row intact; an added span with no manifest entry; a manifest span missing from the cell; an exemption whose reason is blank. Each names its claim.
- [ ] Update `docs/invariants.md` row 1 (depends on: the task above) - Premise: it still reads `Compat alternatives with no probe: PRD 00032.` Remove only that gap text and refresh the probe count. Acceptance: `! rg -qF "Compat alternatives with no probe: PRD 00032." docs/invariants.md`.

**Exit Criteria**: `dev/bin/verify-compat` and `dev/bin/release-checks` exit 0, and `git diff --stat origin/master -- skills .claude-plugin hooks` is empty. No release is needed.

## Test Strategy

### Critical Scenarios
- **Happy path**: the unchanged table passes table-only and every matrix run.
- **Edge case**: `sys.last_exc` on 3.11 fails with `AttributeError` in a fresh interactive child, and passes on 3.12.
- **Error case**: removing `3.12+ only` from the `onexc` cell fails with the row named.

## Risks

- **Manifest size**: about 80 spans. Mitigation: three commits at most, grouped by section; each must pass the gate with no temporary exemption.
- **Runtime**: the child interpreter and 15 extra runs. Mitigation: compare `time dev/bin/verify-compat` with the PRD 00015 run.
- **Unrelated failure read as the expected one**: Mitigation: each marked entry names its exception type.
