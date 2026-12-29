# Discovery: Probe every compat-table row, and the alternatives too

## Classification
Depth: standard | Date: 2026-12-29
Source: `idea.md` beside this file.

Rationale: the idea states what and why, the fix is in one gate (`dev/bin/verify_compat_probes.py` and its tests), and two or three approaches exist for the exempt list and the alternative check.

## Problem
`dev/bin/verify-compat` runs 43 probes (`ASSERTIONS` in `verify_compat_probes.py`) against `skills/check-python-compat/references/compat-table.md`. The table has about 73 table rows plus a prose list of 19 PEP 594 modules. A row that no probe names can be deleted, moved or changed and the gate stays green (invariant 1 in `AGENTS.md` is only "partly" held; `docs/invariants.md` row 1 points here). The "Alternative" column is not probed at all: four alternatives did not work on the 3.11 floor until a manual triage fixed them. The QA count of "44 of 64 single-row deletions not caught" was not confirmed.

## Requirements

### Must have
- Measure first: record the real count of rows, probed rows and unprobed rows in the PRD, replacing the unconfirmed "44 of 64".
- Row coverage check. Parse each table row (and each module in the PEP 594 prose list) into a key. A row is covered when an assertion `subject` is an exact backticked token in the row's first cell. The check fails when a row is neither covered nor in an explicit exempt list. It runs in `--check-table-only`, so it runs once, on the floor.
- Exempt list: one dict in `verify_compat_probes.py` (one home), `{row key: reason}`. Each entry has a reason of one line. A stale entry fails the gate: the row is gone from the table, or an assertion now covers it.
- Probe every row that a probe can reach. Add the missing probe factories (a signature probe with `inspect.signature` for `shutil.rmtree(onexc=)`; a call probe for `datetime.fromtimestamp(tz=UTC)`). Exempt only rows that no probe can reach: behavioral rows, warnings, PyPI packages, prose such as "no replacement".
- Alternative check. Every alternative that is code runs on the floor version (3.11) and passes, or its row says "3.N+ only" and the check verifies that mark against a probe on the floor (it must fail there). The four known cases are the regression set: `shutil.rmtree(onexc=)`, `calendar.JANUARY`, `sys.last_exc`, `datetime.fromtimestamp(tz=UTC)`.
- `sys.last_exc` cannot be probed with `hasattr` (it exists only after an unhandled exception in an interactive session). Probe it by a check of the table mark plus a `sys.version_info` assertion, or an exempt entry with that reason.
- Tests in `dev/tests/verify-compat-table-crosscheck.test.sh` (uses `--table PATH`): a row deleted from a copy of the table fails; an unprobed row not in the exempt list fails; a stale exempt entry fails; an alternative reverted to a 3.12+ form without the mark fails. Watch each fail against the old gate once (bug-fix discipline).
- Update `docs/invariants.md` row 1 (drop "Compat rows with no probe: intake 00015") and the probe count.

### Nice to have
- Print the list of rows covered only by exempt entries on a green run, as the idea asks ("list the table rows that no assertion names").
- Per-claim granularity for rows that name several symbols (for example `ast.Bytes, ast.Ellipsis, ...`): a row is covered when one symbol is probed today.

### Out of scope
- New rows or new Python versions in the table.
- Probing the `Behavior` tables by behavior (exempt them, with reasons).
- Changing the 3.11 floor or `versions`.
- The 13 skills with no probe (PRDs 00016, 00021).

## Constraints
- Hooks and dev tools run with `python3 -I`; the probe file runs under `uv run --python <ver> --no-project` on 3.11 to 3.15. Standard library only in the row check (it runs on 3.11).
- The gate takes no environment variable that can point it at another table (see the module docstring). Keep `--table` for tests only.
- Invariant 7: a change to `skills/` (the table, for the "3.N+ only" marks) needs a release in the same sitting, and master never carries a failing gate. Keep table edits minimal and batch them.
- Invariant 6: a table edit that users see needs a CHANGELOG entry in the same commit. Gate-only changes do not.
- Release gate (`dev/bin/release-checks`) must stay green; probe runtime across five interpreters must stay short.

## Codebase Context
- **Relevant code**: `dev/bin/verify_compat_probes.py` (459 lines: factories `_compile_probe`, `_hasattr_probe`, `_importable_probe`; `ASSERTIONS`; `_parse_compat_table_boundaries`; `validate_against_compat_table`), `dev/bin/verify-compat` (loops `uv run` over 3.11 to 3.15, runs `--check-table-only` once first), `skills/check-python-compat/references/compat-table.md`.
- **Conventions**: assertion = `{id, boundary, subject, probe}`; `subject` must be an exact backticked token; backport ids are excluded from the boundary check via `_BACKPORT_IDS`; shell tests in `dev/tests/*.test.sh`.
- **Integration points**: `validate_against_compat_table` (add the coverage check beside the boundary check); `ASSERTIONS` (new probes); the table (marks); `docs/invariants.md`.
- **Gap noticed**: the existing parser keeps only lines under `## Added/Removed in 3.N` headings. Rows in other sections (the "Removed in 3.13" heading matches; "Deprecated" is a `###` under 3.12) need care so no row is silently outside the check.

## Approach
- **Chosen**: extend the existing cross-check in `verify_compat_probes.py`. Row keys come from the first backticked token of each table row; exempt dict in the same file; alternatives checked from a small manifest of code alternatives (`ALTERNATIVES`: id, row subject, probe, `floor_ok` or `min_version`), with the table mark verified by text.
- **Why**: reuses the parser, runs once on the floor, keeps one home for each fact (invariant 2), and needs no new tool.
- **Rejected alternatives**:
  - Exempt list in a separate data file: a second home that can drift; a dict next to `ASSERTIONS` is reviewed with it.
  - Auto-extract every backticked alternative and run it: markdown cells mix code, prose and placeholders (`gen.throw(exception)`), so false failures. A manifest plus a rule that every dotted-name alternative needs an entry or an exempt line is safer.
  - Mutation test in CI (delete each row, expect red): slow and duplicates the coverage check; use one test with one deleted row.

## Success Criteria
- Deleting any one table row from a copy of the table makes `--check-table-only --table copy` fail, unless the row has an exempt entry; a scripted loop over all rows confirms 0 uncaught deletions among non-exempt rows.
- Every exempt entry has a one-line reason; a stale entry fails.
- The four known alternatives each have a floor probe; reverting one in a test copy of the table fails the gate.
- `dev/bin/verify-compat` and `dev/bin/release-checks` pass on 3.11 to 3.15.
- `docs/invariants.md` row 1 no longer lists this intake as a gap.

## Risks
- **Large exempt list hides gaps**: require a reason, fail on stale entries, print the exempt rows on a green run, and cap the list in review (target: only unreachable rows).
- **Row-key parse misses prose rows (PEP 594 list)**: treat each module in that list as a row; test that deleting one is caught.
- **Probes that differ per interpreter** (removed or deprecated names warn): the runner already silences warnings; keep that.
- **Table marks change user-visible text**: batch with a release (invariant 7).

## Open Questions
- Real counts of rows, covered and unreachable rows: measure at the start of the PRD (the 44 of 64 figure is unconfirmed).
- Size: if more than about 25 new probes are needed, `/create-prd` may split into (a) coverage gate with exempt list and (b) new probes plus alternative check.

## Discovery Log

Intake 00015 had no `qa-log.md`; the idea gave the problem, both gaps and two notes. Under the standing autonomy policy the open design choices were decided, not asked:

### Q1: Where does the exempt list live?
**Answer**: Decided: one dict in `verify_compat_probes.py`, next to `ASSERTIONS`. Why: one home for the fact, reviewed with the probes. Undo: move it to a data file.

### Q2: Is a row covered at row level or symbol level?
**Answer**: Decided: row level (one probed symbol in the first cell covers the row). Why: matches the idea and keeps the PRD small; per-symbol coverage stays a nice-to-have.

### Q3: How are alternatives checked?
**Answer**: Decided: a manifest of code alternatives, run on the floor, with the "3.N+ only" mark checked by text. Why: auto-extraction from markdown cells gives false failures.

### Q4: Does this need a release?
**Answer**: Decided: only if the table text changes (marks); gate-only changes need none. Why: invariants 6 and 7.
