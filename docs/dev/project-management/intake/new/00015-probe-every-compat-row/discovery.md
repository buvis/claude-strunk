# Discovery: Probe every compat-table row, and the alternatives too

## Classification
Depth: standard | Date: 2026-12-29
Source: `idea.md` beside this file.

Rationale: one release check has two gaps. Row coverage and alternative checks share the same table and probes.

## Problem
`dev/bin/verify-compat` checks claims in `skills/check-python-compat/references/compat-table.md`. A missing row can pass even when a probe names its subject. Deleting either `annotationlib` row leaves the other match. Some probes already check alternatives (calendar and two backports), but the gate accepts all four regressions from [triage](../../../reviews/202612130934-triage.md). This leaves invariant 1 partly enforced.

Baseline at `9feb4a8` (2026-12-29, 43 assertions). Count exact first-cell subject matches separately from deletions that `--check-table-only --table` missed on Python 3.11.18. Each trial changed one item in a fresh copy.

| Unit | Total | Matched | Unmatched | Missed deletions |
|---|---:|---:|---:|---:|
| Markdown data rows | 83 | 37 | 46 | 47 |
| PEP 594 modules in prose | 19 | 3 | 16 | 16 |

The two `annotationlib` matches share one assertion. The calendar alternative catches a deletion without a first-cell match. The separate `lib2to3` prose claim retains its existing check outside these counts.

## Requirements

### Must have
- Recheck the baseline at PRD start. Record the revision and counts by unit. Separate claims that need new probes from claims no probe can reach.
- Account for each data row and each PEP 594 module in both directions. Each needs a probe or a reason for exemption. Each expected item must still exist in its section, even if a note or another row names the same subject.
- Probe every reachable row. One exact backticked subject anywhere in the first cell suffices for that row. For a plain-text feature or a prose module, match its full label or module name. A probe of an alternative alone cannot cover the feature.
- Reject an exemption with a missing or blank reason, more than one line, a missing item or a claim now covered by a probe. Exempt only the claim the probe cannot reach.
- Derive feature boundaries from the table headings as directed by the [roadmap, intake 00015](../../../audit-results/evolution-roadmap-2026-12-22.md). Preserve detection of missing subjects, conflicting sections and wrong version moves. Check backports against the supported floor independently of the standard library addition.
- Check every code choice in each Alternative column, including version-prefixed headers, bare names, syntax and multiple choices in one cell. A changed or unaccounted choice must fail even if the feature and the old probe still pass. A row exemption does not excuse a checkable alternative.
- Run each reachable code alternative on the floor. Unmarked choices must work there. Respect explicit patch limits such as `filter` from 3.11.4. Record an exemption for any alternative the environment cannot test.
- For a `3.N+ only` alternative, confirm the expected incompatibility below the marked version and availability from that version. Reject a wrong minimum or an unrelated failure.
- Update `docs/invariants.md` row 1 with the measured probe count and remove only the gap for intake 00015 after both checks pass.

### Nice to have
- List exempt rows on a green run, as in PRD 00007.
- Check every symbol in a multi-symbol first cell such as `ast.Bytes` and `ast.Ellipsis`.

### Out of scope
- New table rows, new Python versions or a change to the 3.11 floor.
- Testing the behavior described in the Behavior tables. Account for these rows with reasons.
- Rulings outside the compat table (PRDs 00016 and 00021).

## Constraints
- Use the existing uv-managed Python 3.11 to 3.15 matrix. The table-only check uses the standard library. The matrix already supplies pinned `typing_extensions`. Keep `--table PATH` for tests and keep the release input independent of environment overrides.
- Follow `AGENTS.md` invariants 1, 2 and 5 to 8. Recheck facts that need an exemption and date them in the skill with `facts checked`. The table's verification line is separate from the skill stamp that `dev/bin/lint-skills` reads.
- For any edit under `skills/`, identify each ruling changed and why, include the required CHANGELOG entry and arrange an attended release in the same sitting. Keep master green. Gate-only changes need no release.

## Codebase Context
- `dev/bin/verify_compat_probes.py` checks backticked subjects anywhere under the nearest Added or Removed heading. This includes notes, alternatives and nested Deprecated sections. It does not distinguish data rows from other lines.
- `dev/bin/verify-compat` invokes `--check-table-only` first on the floor. Each matrix run also calls `validate_against_compat_table`. The shell tests can invoke table-only mode with the host Python. Only the managed floor run establishes floor compatibility.
- `dev/tests/verify-compat-table-crosscheck.test.sh` and `dev/tests/lint-skills.test.sh` expect the changed 3.14 heading to fail and name the claim. `dev/tests/verify-compat-probes.test.sh` mutates a hardcoded boundary. When boundaries come from headings, falsify the source heading and retain the interpreter failure check.

## Approach
- Extend the existing cross-check. Identify a row by its section, subsection and first-cell label, and a PEP 594 item by module within the list. Keep the expected locations independent of the rows found. Share a probe across explicit locations where appropriate. Preserve escaped pipes inside cells.
- Keep one exemption dictionary in `verify_compat_probes.py`, keyed by the item and, where needed, the alternative. Keep the chosen alternative manifest next to `ASSERTIONS`. Match the relevant cell text and qualification to reviewed probes. Classify prose separately. Never execute Markdown as code.
- Run structural checks in `--check-table-only`. Use the existing matrix for runtime evidence, including the floor, backports and the first supported version of a marked choice. Keep version expectations tied to the table and compare them with actual results.
- Check `shutil.rmtree` for the `onexc` parameter with `inspect.signature`. Reuse the calendar probe. In an isolated interactive interpreter, trigger an unhandled exception before checking [`sys.last_exc`](https://docs.python.org/3.12/library/sys.html#sys.last_exc). Call [`datetime.fromtimestamp(ts, tz=UTC)`](https://docs.python.org/3.11/library/datetime.html#datetime.datetime.fromtimestamp) with a real timestamp.
- **Rejected alternatives**:
  - A separate exemption file separates review of exemptions from review of probes.
  - Executing extracted snippets misreads placeholders such as `gen.throw(exception)`. Matching only dotted names misses `TypeVar` and syntax.
  - Deleting every row in CI duplicates the structural check. Use the full sweep for acceptance and focused regression tests in CI.

## Success Criteria
- A one-time sweep deletes one data row or PEP 594 module per copy. `--check-table-only --table copy` misses zero non-exempt deletions. Deleting an exempt item fails because its entry is stale. Test both `annotationlib` locations independently.
- An added unprobed row without an exemption fails. So do a stale exemption for a now-probed item and an invalid reason. The unchanged table passes.
- Each of four independent edits fails with the affected claim named. Remove the `3.12+ only` mark for `onexc`, `calendar.JANUARY` or `sys.last_exc`, or drop `ts` from `datetime.fromtimestamp(ts, tz=UTC)`. Changing a mark to a later, incorrect version also fails.
- In `dev/tests/verify-compat-table-crosscheck.test.sh`, use `--table PATH` for focused regressions. Confirm that each new bug regression fails against the old gate. Test new exemption rules with invalid entries. Keep the existing heading and interpreter checks effective in all three scripts.
- `dev/bin/verify-compat` passes across all five interpreters, `dev/bin/release-checks` passes, and `docs/invariants.md` row 1 records the result.

## Risks
- **False coverage.** Three first cells have no backticks. A first-token key also merges both `annotationlib` rows. Include both cases in the coverage tests.
- **False exemptions.** Review each reason. For example, `typing_extensions` is available in the matrix even though the table-only check has no third-party packages.
- **Runtime.** Compare warm-cache run times with the baseline. Reuse the five interpreter runs and keep the exhaustive sweep out of the release path.
- **Platform differences.** On the review Mac at `9feb4a8`, uv Python 3.11 and 3.12 lacked `msilib`, `nis`, `ossaudiodev` and `spwd`. Local absence cannot prove removal. Distinguish unavailable builds from version changes and retain checks where supported.

## Open Questions
- At PRD sizing, count new probes after reuse. If more than about 25 are needed, consider two stages. First pair row coverage with its probes and justified exemptions. Then pair alternative coverage with its probes. Each stage must pass the gate without temporary exemptions.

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

Review clarification for Q4 (2026-12-29). Invariant 7 also covers a date stamp added to `SKILL.md`. A PRD must leave the release to an attended session.

### Review 2026-12-29
- Row identity: match each expected location in both directions, including exempt items. Decided by the reviewer. Why: either `annotationlib` deletion passed. Other options: explicit table IDs, occurrence counts.
- Probe reach: separate row and alternative exemptions and account for platform support. Decided by the reviewer. Why: the matrix can check some third-party claims and lacks some standard modules. Other options: per-platform lists, a separate dependency run.
- Alternative coverage: bind every code choice to its cell and reviewed probe. Decided by the reviewer. Why: a dotted-name rule misses syntax and stale probes. Other options: annotated cells, per-cell fixtures.
- Floor evidence: exercise all four cases and check marked boundaries in the matrix. Decided by the reviewer. Why: floor failure alone cannot verify a minimum and a missing timestamp fails everywhere. Other options: paired interpreter runs, dedicated boundary fixtures.
- Boundary source: derive feature versions from headings and test falsified headings. Decided by the reviewer. Why: roadmap 00015 rules out a second handwritten boundary. Other options: generated manifest, separate table reader.
- Baseline: record row matches and deletion results separately. Decided by the reviewer. Why: the two measures differ. Other options: PRD-only measurements, a linked audit.
- Exemption review: apply the skill date and release rules and leave green-run reporting optional. Decided by the reviewer. Why: a reason alone does not date a fact. Other options: a release checklist, a per-exemption review ledger.
- Sizing: keep one discovery and pair each check with its probes if split. Decided by the reviewer. Why: enabling coverage first would require temporary exemptions. Other options: one PRD, probes before enforcement.
