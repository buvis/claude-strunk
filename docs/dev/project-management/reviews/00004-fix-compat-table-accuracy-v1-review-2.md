---
prd: 00004-fix-compat-table-accuracy-v1.md
cycle: 2
date: 2026-12-13
head_sha: 4ba16e2e2b5d6e12e148c738edfdf8c7c7949cf5
codex_thread_id: 01a26eec-e8fa-7172-ae59-43e30e15d602
reviewers: alice,blake,bob,carl
---

# Review: 00004-fix-compat-table-accuracy-v1 (cycle 2)

Diff range: `390441e8413c3ea5d821d14fcb49002bcd321bcc..4ba16e2e2b5d6e12e148c738edfdf8c7c7949cf5`

codex_rung_guard: not fired

Scope: incremental review of the cycle-1 rework. The only product change in range is
`skills/check-python-compat/references/compat-table.md` (the `link_to`/`hardlink_to` argument order
and the `pty.master_open` return shape, commit 609108f); the rest of the diff is work-management
artifacts (autopilot metrics, the cycle-1 review file, the ledger and the check queue). Docs-only.

Reviewer note: Bob's first dispatch resumed the cycle-1 codex thread and returned a review of a
different PRD's work (`dev/bin/lint-skills`, `dev/tests/lint-skills.test.sh`, `.github/workflows/lint.yml`),
none of which is in this diff. That output was rejected and Bob was re-dispatched once on a fresh
codex thread with a correction block; the retry's output is what this file consolidates.

Carry-forward: the cycle-1 check queue (`00004-fix-compat-table-accuracy-v1-checks-1.json`) holds one
entry, `git log -1 --format=%B 390441e…`, with `result.exit: 0`. Nothing carried forward.

Mechanical test checks: no `[MECH]` lines this cycle (docs-only diff, no test surface).

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [1/4] | 🟠 | The CHANGELOG entries and disposition table are not in the same commit as the last table change. The CHANGELOG commit is 244eee2. Commit 609108f changed compat-table.md afterwards (link_to/hardlink_to argument order and pty.master_open return shape). The probe evidence for those two rows was not updated and the commit body is empty. HEAD is now a chore(autopilot) commit, so `git log -1 --format=%B` does not hold the S1-S9 rows. | CHANGELOG.md | general | BLAKE |
| R2 | [1/4] | 🟡 | The S2 and S9 probe cells in the disposition table are paraphrases, not runnable commands with output. S2 reads "compile() on Python 3.14.10 -> OK" and S9 reads `compile("try: import tomllib except: import tomli")`. The spec asks for the probe command and its output. | CHANGELOG.md | general | BLAKE |
| R3 | [1/4] | 🟡 | The CHANGELOG Fixed entry names only S1, S4, S5 and S9. The PEP 758 row, the new 3.13 section and the completed removed-API lists are mentioned only under Changed, in generic terms. | CHANGELOG.md:23 | general | BLAKE |
| R4 | [1/4] | 🟡 | Cycle 2 changes the compatibility table without updating the changelog in the same commit, as task 7 requires. Put the changelog entries and S1–S9 disposition table in the final table-changing commit. | skills/check-python-compat/references/compat-table.md:47 | 7 | BOB |
| R5 | [1/4] | 🟡 | The hard-link row explains the argument order twice. Keep the concrete migration `existing.link_to(new)` becomes `new.hardlink_to(existing)` and remove the trailing explanation. | skills/check-python-compat/references/compat-table.md:47 | 8 | BOB |

### Auto-dismissed (ledger)

- [BLAKE] 🟠 Success criterion "each row and each added removal is backed by a probe in the commit-body disposition table" is not met. The only disposition table (commit 244eee2) covers S1-S9. It has no probes for the 3.12/3.13/3.14 removal names, the TypeIs/ReadOnly/PEP 696/copy.replace rows, or the 3.15 rows (profiling, frozendict, sentinel, TypeForm, lazy import, unpacking in comprehensions, the four 3.15 removals). That evidence sits in docs/dev/tmp/00004-disposition-draft.md, which the commit says is gitignored and not committed. The table commits fb630a4, 27a6167 and a7dad19 have bare subject-only messages. | File: skills/check-python-compat/references/compat-table.md — single-voice; the existing section layout predates this PRD and the PRD does not ask for a reorganisation
- [BLAKE] ⚪ The "Deprecated since" cells for sqlite3.version and importlib.abc.ResourceReader say 3.13. A 3.13.18 probe shows sqlite3.version warns "removed in 3.14" on 3.13, so that cell is plausible. The ResourceReader value was not re-checked. | File: skills/check-python-compat/references/compat-table.md:109 — single-voice; the existing section layout predates this PRD and the PRD does not ask for a reorganisation
- [BLAKE] ⚪ The optional "raising the floor" procedure note is absent from the header. It is a nice-to-have, so the omission is acceptable. | File: skills/check-python-compat/references/compat-table.md:3 — single-voice; the PRD marks it nice-to-have

## Alice

Consensus lens, Claude subagent, incremental scope. Verified both cycle-1 🟠 rows against the code
with live probes: on 3.11 `e.link_to(n)` created `n` with `st_nlink` 2, and on 3.13
`n.hardlink_to(e)` gave the same result, so the new argument order is correct; on 3.13
`os.ttyname(slave_fd)` returned a real path that survived closing the slave fd, so the new
`pty.openpty` cell is correct. Found no regression: the only product change is those two cells,
with table structure, column count and section order unchanged. Re-raised no settled decision.
No issues found.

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

## Blake

Blind lens, PRD only. Located the code himself and re-probed 3.12 through 3.15: the title, the
freshness stamp and EOL note, the four What's New URLs and five PEP URLs, every acceptance `rg`,
the PEP 758 row and its SKILL.md quick-ref cell, the "Added in 3.13" section and its placement,
every required 3.12/3.13/3.14 removal, the "Added in 3.15" section (probes confirmed `[*x for x in xs]`
and `lazy import os` compile, `frozendict`, `sentinel` and `TypeForm` exist, and the four removed
names are absent), the SKILL.md retarget and the README trigger row. His findings are all about the
durability and placement of the probe evidence in the commit record, not about the table's content.
2 🟠, 2 🟡, 2 ⚪ raised; 1 🟠 and 2 ⚪ auto-dismissed against the ledger.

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
B15: fail
B16: pass
B17: pass
B18: pass
B19: pass

## Bob

Doubt lens plus de-slop, codex (static sandbox, inlined context and diff; retry on a fresh thread
after the resumed thread answered about another PRD). Two FIX items, both 🟡: the changelog not
riding in the same commit as the final table change, and the hard-link row explaining the argument
order twice. No VERIFY items, so no check queue was written this cycle. No KNOWN items.

FIX: R4, R5 above.
VERIFY: (none)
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

UI and design lens, gemini on the copilot backend (model gemini-3.8-flash, exit 0). Read the full
cycle-2 diff and the review context, re-ran `dev/tests/lint-skills.test.sh`, `dev/bin/lint-skills`
and `dev/bin/release-checks`, and probed several bash behaviours. Part of his exploration wandered
into `dev/bin/lint-skills`, which is outside this diff; his reported verdict is no issues on the
reviewed change.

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

Verdict: 5 findings
Tests: none (docs-only)
