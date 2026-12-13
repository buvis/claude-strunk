---
prd: 00004-fix-compat-table-accuracy-v1.md
cycle: 1
date: 2026-12-13
head_sha: 390441e8413c3ea5d821d14fcb49002bcd321bcc
codex_thread_id: 01a26edd-581d-7d90-99cc-7d06161efd29
reviewers: alice,blake,bob,carl
---

# Review: 00004-fix-compat-table-accuracy-v1 (cycle 1)

Diff range: `798f3a8d77e185d26a9c589666a1c3cbff8726d6..390441e8413c3ea5d821d14fcb49002bcd321bcc`

codex_rung_guard: not fired

Scope: full review (cycle 1). Docs-only diff: `skills/check-python-compat/references/compat-table.md`, `skills/check-python-compat/SKILL.md`, `README.md`, `CHANGELOG.md`, plus work-management artifacts.

Consolidation note: `consolidate_findings.py` merged five distinct citations in the same file into one row after line-suffix stripping (its own warning names them). That merge was lossy — it folded Alice's two wrong-`Deprecated since` findings and Carl's section-placement finding into the `ctypes.SetPointerType` row. The table below splits them back by hand; every other row is the script's output verbatim.

Reviewer-claim verification run this cycle (interpreter probes, not reviewer assertions):

- `pathlib.Path.link_to` / `hardlink_to`: docstrings on 3.11 confirm the receiver/argument roles are reversed between the two.
- `pty.master_open` returns `(master_fd, slave_name)`; `pty.openpty` returns `(master_fd, slave_fd)` (3.13 docstrings).
- `ctypes.SetPointerType` on 3.14 is `warnings._deprecated(...); pointer.set_type(cls)` — not a no-op.
- `sqlite3.version` and `importlib.abc.ResourceReader` both emit `DeprecationWarning` on 3.12.16, so "Deprecated since 3.13" is wrong in both rows.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [1/4] | 🟠 | The hard-link replacement reverses the receiver and argument. Replace `existing.link_to(new)` with `new.hardlink_to(existing)` so callers create the link at the intended path. | skills/check-python-compat/references/compat-table.md:47 | 4 | BOB |
| R2 | [1/4] | 🟠 | `pty.openpty()` returns two file descriptors, while `pty.master_open()` returned a master descriptor and a slave path. Show how to get the path with `os.ttyname(slave_fd)` and close the slave descriptor when the caller only needs its path. | skills/check-python-compat/references/compat-table.md:110 | 4 | BOB |
| R3 | [1/4] | 🟡 | `ctypes.SetPointerType` row says "the function was a no-op since Python 3.1" and "no replacement needed". A 3.14 probe shows the source is `warnings._deprecated("ctypes.SetPointerType", remove=(3, 15)); pointer.set_type(cls)`, so it does real work. Fix: state it was deprecated and removed in 3.15, and point to `pointer.set_type(cls)`. | skills/check-python-compat/references/compat-table.md:173 | 5 | ALICE |
| R4 | [1/4] | 🟡 | The "Deprecated since" column gives 3.13 for `sqlite3.version`; on 3.12 with `-W error` it raises a DeprecationWarning, so it was deprecated in 3.12. | skills/check-python-compat/references/compat-table.md:109 | 4 | ALICE |
| R5 | [1/4] | 🟡 | Same wrong "Deprecated since 3.13" value for `importlib.abc.ResourceReader`; the 3.12 probe shows the warning. | skills/check-python-compat/references/compat-table.md:111 | 4 | ALICE |
| R6 | [1/4] | 🟡 | Only S1-S9 have probes in the commit-body disposition table (244eee2). The Success Criteria require each 3.13 and 3.15 row and each added removal to be backed by a probe in that table. Those probes sit in docs/dev/tmp/00004-disposition-draft.md, which is gitignored scratch. The evidence for the new rows is therefore not durable. | N/A | general | BLAKE |
| R7 | [1/4] | 🟡 | The `ImpImporter` alternative drops the original search directory. Use `importlib.machinery.PathFinder.find_spec(name, [directory])` for directory-scoped searches and keep `importlib.util.find_spec(name)` for ordinary lookup. | skills/check-python-compat/references/compat-table.md:46 | 4 | BOB |
| R8 | [1/4] | 🟡 | The `unittest` row describes only deprecated `assert*` aliases, leaving out `failUnless`, `failIf`, and related aliases. Include both families so the skill catches those removed calls. | skills/check-python-compat/references/compat-table.md:41 | 4 | BOB |
| R9 | [1/4] | 🟡 | The `locale.resetlocale` replacement hard-codes `LC_ALL`. Preserve the caller's category so a call that resets only `LC_NUMERIC` does not change all locale settings. | skills/check-python-compat/references/compat-table.md:141 | 4 | BOB |
| R10 | [1/4] | 🟡 | `MappingProxyType` reflects later mutations to its backing dict. Show `MappingProxyType(dict(mapping))` for a read-only snapshot and note that it provides no hashable replacement. | skills/check-python-compat/references/compat-table.md:155 | 5 | BOB |
| R11 | [1/4] | 🟡 | The source paths render as one Markdown paragraph of plain text. Use a list of HTTPS links with one URL per source line so each source is easy to open. | skills/check-python-compat/references/compat-table.md:5 | 3 | BOB |
| R12 | [1/4] | 🟡 | The S1 design instructs maintainers to restore a Python 3.10 row that the PRD requires them to delete. Replace the conflicting instructions with the shipped disposition and keep the boundary probe in the commit record. | docs/dev/project-management/designs/00004-fix-compat-table-accuracy-v1-design.md:31 | 3 | BOB |
| R13 | [1/4] | 🟡 | The Fixed entry repeats the audit history and probe details. State the user-facing corrections in one short sentence and keep the evidence in the disposition table. | CHANGELOG.md:23 | 7 | BOB |
| R14 | [1/4] | 🟡 | Place 3.13 removals under "Added in 3.13" instead of keeping a separate top-level section after 3.14. | skills/check-python-compat/references/compat-table.md:129 | 4 | CARL |
| R15 | [3/4] | ⚪ | The disposition table sits in 244eee2, not in HEAD (390441e is an autopilot chore commit), so a literal `git log -1 --format=%B` does not show S1-S9. Content is complete; process deviation only. | CHANGELOG.md:30 | 7 | ALICE, BLAKE, BOB |
| R16 | [1/4] | ⚪ | The heading "Removed in 3.13 (work on 3.11/3.12 but emit warnings there)" now also covers the new rows. `typing.io` raised no warning on 3.12 with `-W error`, so the "emit warnings" claim does not hold for every row. | skills/check-python-compat/references/compat-table.md:129 | 4 | ALICE |
| R17 | [1/4] | ⚪ | The optional "raising the floor" procedure note is absent from the table header. It is marked nice-to-have, so this is only a gap. | skills/check-python-compat/references/compat-table.md:3 | general | BLAKE |
| R18 | [1/4] | ⚪ | CHANGELOG entry claims the `isinstance(list[int], type)` boundary was fixed in the table when the row was deleted as sub-floor. | CHANGELOG.md:23 | 7 | CARL |

## Alice

Consensus lens, Claude subagent. Probed the `urllib.request.URLopener`, `pty.master_open`, `sqlite3.version` and `importlib.abc.ResourceReader` removals (present on 3.13, absent on 3.14), the four 3.15 removals and `typing.TypeForm`. Confirmed the `rg` acceptance checks for the floor raise return nothing, and that the `isinstance` row is deleted per the PRD Must-have (the design doc said to move it). Docs-only change, no test surface. 3 🟡, 2 ⚪.

R1: pass
R2: pass
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: fail
R10: pass
R11: pass
R12: pass
R13: pass

## Blake

Blind lens, PRD only. Located the code himself and ran live probes on 3.12 through 3.15: the 3.12, 3.13 and 3.14 removals and the 3.15 additions and removals all behave as the table claims. Verified the header stamp ("Verified against Python 3.15, 2026-12-13", 3.11 EOL October 2027), the 4 What's New URLs and 5 PEP URLs, the section order, the PEP 758 row placement, the SKILL.md retarget (frontmatter, scope line, "Fix for 3.11" column, PEP 758 quick-ref row), the README trigger row, and both CHANGELOG entries under `[Unreleased]`. 1 🟡, 2 ⚪.

B1: fail
B2: pass
B3: pass
B4: pass
B5: pass
B6: pass
B7: pass
B8: pass
B9: pass
B10: pass
B11: pass
B12: pass
B13: pass
B14: pass
B15: pass
B16: pass
B17: pass
B18: pass
B19: pass

## Bob

Doubt lens plus de-slop, codex (static sandbox, inlined context and diff). Nine FIX items on replacement-cell accuracy and presentation, one VERIFY on the commit-body disposition evidence, no KNOWN items. His two 🟠 items (`link_to`/`hardlink_to` receiver order, `pty.master_open` return shape) were independently confirmed by interpreter probes this cycle.

FIX: R1, R2, R7, R8, R9, R10, R11, R12, R13 above.
VERIFY: `git log -1 --format=%B 390441e8413c3ea5d821d14fcb49002bcd321bcc` for all nine S1-S9 dispositions and the boundary commands and outputs for each new feature and removal (queued in `00004-fix-compat-table-accuracy-v1-checks-1.json`).
KNOWN: (none)

R1: pass
R2: pass
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: fail
R10: pass
R11: pass
R12: pass
R13: pass

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

UI and design lens, gemini on the copilot backend. Re-ran `dev/bin/release-checks` and `dev/tests/lint-skills.test.sh`, re-ran the task-3 acceptance `rg` commands, and compared the section headings against the pre-change file. Found no TODO/FIXME markers. 1 🟡, 1 ⚪ on table organisation and CHANGELOG wording.

R1: pass
R2: pass
R3: pass
R4: pass
R6: pass
R7: pass
R8: pass
R9: pass
R10: pass
R11: pass
R12: pass
R13: pass

Verdict: 18 findings
Tests: none (docs-only)
