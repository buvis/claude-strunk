# Add a compat-table verify script to the release preflight

> Done on 2026-12-14. The loop stalled this PRD at the rework cap (`cap_regression`, batch 202612130934) with its code on master. The open findings were fixed by hand: `docs/dev/project-management/reviews/202612130934-triage.md`.

## Problem

`skills/check-python-compat/references/compat-table.md` is the repo's only dated-facts artifact and its churn leader (4 of 15 commits touch it), yet every refresh is prose recall: someone re-reads the What's New pages and edits rows by hand. That process has now failed twice. The 2026-07-08 audit falsified two rows and found an entire missing version section ("Added in 3.13") in minutes by running mechanical probes via `uv run --python 3.10` through `3.14` - checks nothing in the repo can reproduce. The table header claims "Verified against Python 3.14" but no tool can re-verify it. PRD 00004 fixes today's errors; nothing stops the next batch.

## Solution

Add `dev/bin/verify-compat`: a bash driver plus one Python probe file running ~20-30 mechanical assertions (import, hasattr, compile-of-syntax-string, small behavior probes) under each of Python 3.11-3.15 via `uv run --python`. Each assertion encodes one table claim and its version boundary, asserting the expected outcome on both sides. Wire it into `dev/bin/release-checks` so a falsified probed claim aborts the release. Rows needing third-party packages or judgment (Pydantic behavior, characterization wording) stay prose-verified; the script locks the mechanically checkable core.

## Requirements

### Must have
- `dev/bin/verify-compat` (no args) runs the probe file under Python 3.11, 3.12, 3.13, 3.14, and 3.15 via `uv run --python <ver>` and exits non-zero on any failed assertion, printing one line per failure: claim, interpreter version, expected, actual.
- ~20-30 assertions, each traceable to a specific compat-table row, each checked on both sides of its version boundary where the boundary falls inside 3.11-3.15.
- Probes for every claim the 2026-07-08 audit falsified or found missing that keeps a boundary inside 3.11-3.15: PEP 758 unparenthesized `except A, B:` (SyntaxError on <=3.13, compiles on 3.14); the 3.13 additions (`typing.TypeIs`, `typing.ReadOnly`, PEP 696 TypeVar defaults, `copy.replace()`) absent on 3.12, present on 3.13. (PRD 00004 deletes the isinstance-flip, int-str-limit and LiteralString rows: their boundary is the 3.11 floor.)
- The probe file parses on 3.11: version-gated syntax is exercised only through `compile()`/`exec()` of strings, never as literal code.
- `dev/bin/release-checks` calls `dev/bin/verify-compat`.
- Match the existing `release` conventions: `set -euo pipefail`, no piping to `head`/`tail`.
- If a CI lint workflow exists at implementation time (backlog 00005, possibly folded into 00003), add a verify-compat step to it; if none exists, the release preflight is the only gate and that is acceptable.

### Nice to have
- On success, list table rows that have no probe, so new rows prompt new assertions.
- A summary line on success ("N assertions x 5 interpreters, 0 failures").

## Implementation

### Module: verify-compat (driver)
- **Location**: `dev/bin/verify-compat`
- **Responsibility**: Loop the five interpreters via `uv run --python`, invoke the probe file under each, aggregate exit status.
- **Exports**: CLI `dev/bin/verify-compat` (no args).

### Module: compat probes
- **Location**: `dev/bin/verify_compat_probes.py`
- **Responsibility**: Declare the assertion manifest (claim id, table row, boundary version, probe, expected outcome per side); run the assertions applicable to `sys.version_info`; print failures, exit non-zero.
- **Exports**: Script invoked by the driver (not an importable package).

### Module: release (preflight wiring)
- **Location**: `dev/bin/release-checks`
- **Responsibility**: Existing pre-release checks, run by the shared release script; gains a call to verify-compat.
- **Exports**: Script `dev/bin/release-checks` (no args; run from the repo root).

### Dependencies
- Runs after PRD 00004: assertions encode the corrected rows. Written against today's table they would either fail or freeze known-false claims.
- compat probes: stdlib only, except probes that assert a third-party fallback works (e.g. the `typing_extensions` TypeIs backport on 3.11 and 3.12) - run those via `uv run --with typing_extensions`.
- verify-compat driver: depends on [compat probes]; requires `uv` on PATH (interpreters download on first run, cached after).
- release: depends on [verify-compat driver].

## Tasks

### Phase 0: Foundation
- [ ] Build the assertion manifest from the corrected (post-00004) table: claim id, table row, boundary version, probe kind, expected outcome per side - Acceptance: >=20 assertions; the audit's falsified/missing claims inside 3.11-3.15 (PEP 758, 3.13 additions) all present; each maps to a row in the current table.

### Phase 1: Core
- [ ] Write `dev/bin/verify_compat_probes.py` implementing the manifest - Acceptance: `uv run --python 3.11 dev/bin/verify_compat_probes.py` parses and runs on 3.11 (all gated syntax behind `compile()` strings); each interpreter reports its applicable assertions.
- [ ] Write the `dev/bin/verify-compat` bash driver looping 3.11-3.15, matching `release` style; stage it with `git add --chmod=+x dev/bin/verify-compat` (the probe file runs through `uv run` and needs no exec bit) - Acceptance: a full run is green on all five interpreters; `git ls-files -s dev/bin/verify-compat` shows mode 100755.
- [ ] Prove the harness detects a falsified claim - Acceptance: temporarily inverting one expected value (e.g. asserting that unparenthesized `except A, B:` compiles on 3.13) makes the run fail naming that claim and interpreter; then revert. (Regression-test intent per testing.md: this is the defect class the script exists to catch.)

### Phase 2: Integration
- [ ] Add a call to `dev/bin/verify-compat` in `dev/bin/release-checks` - Acceptance: with a deliberately broken assertion, `dev/bin/release-checks` exits non-zero; green after revert.
- [ ] Add a verify-compat step to the CI lint workflow if one exists - Acceptance: CI run passes with the step, or the absence of a workflow is recorded in the commit message and the step is skipped.

## Success Criteria

- `dev/bin/verify-compat` is green across 3.11-3.15 against the corrected table.
- Inverting any probed claim's boundary makes the script, and therefore `dev/bin/release`, fail naming the claim.
- PEP 758 and the 3.13 additions, the audit claims that keep a boundary inside 3.11-3.15, are permanent assertions that can never again ship silently wrong.
- A full run completes in a few minutes with a warm uv cache and assumes no system Python.
