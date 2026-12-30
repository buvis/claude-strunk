# Assumptions ledger: 00015-probe-compat-table-rows-v1

## 1: Rewrite the compat row coverage baseline record with the correct recount

- Running `recount.py` (named in the Verify step) was allowed, and its output stands in for the blocked `recount-7988ee7.txt`.
- "Byte-identical tests" means the `dev/tests/verify-compat*` files, because other test files differ between the two revisions.
- The `calendar.January/February` row goes in "needs a probe" with a note that the old gate already catches its deletion.
- The `## Exemption evidence` heading has no body until task 7.
- The long table cells for the t-string and asyncio child-watcher rows are shortened in the record; their exact text is in the table.

## 2: Finish parse_table_items and --list-items

- The duplicated-PEP-594-line case checks the item count only, not the exit status: the contract makes a duplicate key a coverage error, not a `--list-items` error.
- PEP 594 labels come out in line order; a second marker line with new modules (`foo`, `bar`) lists them after the 19 real modules with exit 0.
- The label of the "Invalid escape" row is the whole first cell.
- `wc -l <<<"$items"` gives the same count as the old pipe when the output is not empty.

## 3: Add rows to every assertion and the 42 probes

- New entries write the boundary as `"boundary": (3, N)` inside the entry after their `"id"` key (tests edit scratch copies by that shape).
- The probes module imports with the system `python3` and has no top-level `typing_extensions` import.
- The two `annotationlib` rows are compared as a set; the label `multiline and more` must fail the first-cell rule.
- A prose line added after the first table line changes no item; `typing-typeis` is unaffected by the crosscheck table edits.
- `uv run` passes `PYTHONPATH` to the probe interpreter (the fake-module case relies on it; its aifc FAIL line confirms it).
- The 42 new assertions are appended after the 43 old ones; section names are module-level string constants; the 3-arg throw is `g.throw(ValueError, ValueError(), None)`.

## 4: Row coverage check, EXEMPT_ITEMS and validate_exemptions

- The probe for the `locale.format` row is `removed-api-locale-format` and for `asyncore` it is `removed-module-asyncore` (ids from case 9).
- A deleted probed row reports `probe <id> names no table item`; a deleted exempt item reports `exemption is stale; names no table item`.
- Overriding an existing `EXEMPT_ITEMS` key with a malformed reason produces only the reason-shape error.
- A key both missing from the table and with a bad reason prints both lines, the stale line first.
- Python's default string order is the contract's "(section, label) then reason" order.
- The 12 Behavioral exemptions share one reason string; a `_row_line` helper serves both validators; `validate_row_coverage` leaves missing exemption keys to `validate_exemptions`.

## 5: Sweep acceptance script

- A row case deletes the one table line whose section and first cell (text between the first two `|`) equal the item; a PEP 594 case deletes "`` `mod`, ``" or, for the last module, "``, `mod` ``".
- A row case that matches no line, or more than one, or whose copy fails the `--list-items` check, counts as missed.

## 6: docs/invariants.md row 1

- `len(ASSERTIONS)` was measured with `uv run --no-project python`; the "Status on 2026-12-22" header line stays as it is.

## 7: Exemption evidence and table defects

- "One entry per exempt item" means one entry per fact-based exemption; the 12 Behavioral rows are listed without evidence because they are exempt by scope.
- The tarfile defect rests on an extra probe (C5) described in prose in the record.
- The multi-name-row gap is recorded as a gate rule, not a table defect.

## 8: [D1] PEP 594 paragraph, probe module split, shared first-cell helper (review cycle 1)

- Tests: in case D the fixture re-emits the original `## ` heading after the injected one, so the following rows keep their section.
- Tests: the "copy alone" case looks at combined stdout and stderr for the missing module name.
- Tests: a wrapped continuation line is any fixture line that starts with a backtick.
- Implementation: the backport comment moved with `_BACKPORT_IDS` into `compat_table.py`; the paragraph helper is named `_pep594_paragraphs`.
- Orchestrator: removed the two `# noqa: E402` markers and the unused `_resolve` import Ivan added, before the commit.
- Step 7: `dev/tests/lint-skills.test.sh` also copies `verify_compat_probes.py` into a scratch repo; the task contract missed that site. Fixed in `5c88739`.

## 9: [D1] Sweep without mapfile (review cycle 1, micro lane)

- The regression check is static (no `mapfile`, `readarray` or `declare -A` on a code line of the sweep), because the sweep must not run in CI.
