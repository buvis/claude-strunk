# Raise the compat floor to 3.11 and fix the compat-table rows

## Problem

`skills/check-python-compat/references/compat-table.md` is the plugin's one lookup table, and the skill tells Claude to treat it as ground truth, so every wrong row reaches user code. Its floor has expired: the header (`skills/check-python-compat/references/compat-table.md:3`) says Python 3.10 "remains the correct floor until" its October 2026 end-of-life. That date has passed, and Python 3.15.0 final has shipped (`uv run --python 3.15 python -V` printed 3.15.2 on 2026-12-10). So the table teaches an EOL floor and stops at 3.14, and the 3.10 floor leaks into the SKILL.md frontmatter description, its scope line, its quick-ref "Fix for 3.10" column and the README trigger row. The table also still carries the correctness defects that PRD 00002's doubt review found: that report was lost, a 2026-07-08 live audit rebuilt the list (Appendix), and none of it was fixed. On 2026-12-10 the table still has no PEP 758 row and no "Added in 3.13" section, and local probes found 17 removals missing from the 3.12-3.14 lists.

## Solution

One compat pass to the new span. Raise the floor to 3.11: retitle the table to 3.11-3.15, delete every row whose version boundary sits at or below 3.11 (its fallback column has no reader anymore), add an "Added in 3.15" section, and retarget every 3.10 surface (SKILL.md, README). In the same pass, fix the rows the audit found, bounded to Appendix S1-S5 and S9, the PEP 758 row, a new "Added in 3.13" section and the 3.12-3.14 removed-API lists. No other row is re-audited. The evidence is local `uv run --python 3.1x` probes (3.11 to 3.15 are available through uv), recorded per finding in the commit body; the What's New and PEP URLs go into the table header as the checkable source list. There is no web fetch. Keep the self-expiry pattern: the header names the next trigger (3.11 EOL, October 2027). Release: minor release, attended, after the batch; it is not a task here.

## Requirements

### Must have
- Floor raised to 3.11 on every surface: table title "Python 3.11–3.15 Compatibility Table"; section labels and column headers that name 3.10 name 3.11 only; SKILL.md frontmatter description retargeted to 3.11+ (triggers "python 3.11 compatible" and "does this work on 3.11"), scope line 3.11–3.15, quick-ref column "Fix for 3.11"; README trigger row "python 3.11 compatible". No line under `skills/check-python-compat/` or in `README.md` names 3.10.
- Rows at or below the floor deleted, not relabeled. In the table: the whole "Added in 3.11" section (closes S4 and S5), the "Pydantic-specific (3.10)" block, the isinstance(list[int], type) row of the 3.12 behavior table (closes S1: the flip is at 3.11; a probe printed False on 3.11.18), and the "Safe patterns across 3.10–3.14" block (each pattern in it guards a 3.10 boundary). In the SKILL.md quick-ref: the rows for tomllib (closes S9), datetime.UTC, fromisoformat "+0530", isinstance(list[X], type), Self, ExceptionGroup, TaskGroup and Pydantic locally-defined models.
- PEP 758 row in "Added in 3.14", "New syntax" (S2): unparenthesized `except A, B:` (no `as` clause) compiles on 3.14+ and is a SyntaxError on 3.13 and below; the trap is code written on 3.14 that breaks older targets. The SKILL.md quick-ref gains the matching row; its fix cell is exactly `except (ValueError, TypeError):`.
- A "## Added in 3.13" section between the 3.12 and 3.14 sections (S3): typing.TypeIs (PEP 742), typing.ReadOnly (PEP 705), PEP 696 TypeVar defaults, copy.replace(). Probed 2026-12-10: absent on 3.12.16, present on 3.13.18. The pre-3.13 alternative for TypeIs and ReadOnly is the typing_extensions backport, which imports on 3.11.
- Removed-API lists completed with the removals a 2026-12-10 probe found missing (present on the previous version, absent on the named one). 3.12: the unittest TestCase alias methods (assertEquals and the rest), configparser.SafeConfigParser, ssl.wrap_socket, ssl.match_hostname, locale.format, pkgutil.ImpImporter, pathlib.Path.link_to. 3.13: tkinter.tix, unittest.makeSuite, configparser.LegacyInterpolation, locale.resetlocale, re.template, typing.io. 3.14: urllib.request.URLopener, sqlite3.version, pty.master_open, importlib.abc.ResourceReader.
- A "## Added in 3.15" section with at least what a 2026-12-10 probe found on 3.15.2 and not on 3.14.10: module profiling; builtins frozendict and sentinel; typing.TypeForm; syntax lazy import and unpacking in comprehensions (`[*x for x in xs]`); removed typing.no_type_check_decorator, ctypes.SetPointerType, http.server.CGIHTTPRequestHandler, platform.java_ver. Add a further row only with a probe.
- Header renewed: freshness stamp "Verified against Python 3.15, <date>"; a self-expiry note that names 3.11 EOL, October 2027; a source list with one URL per line: the What's New pages for 3.12 to 3.15 (docs.python.org/3/whatsnew/3.1N.html) and PEPs 594, 696, 705, 742 and 758 (peps.python.org/pep-0NNN/).
- CHANGELOG `[Unreleased]`: a Changed entry for the floor raise and the 3.15 coverage, and a Fixed entry for the corrected rows, in the same commit as the last table change.
- The body of that commit holds a disposition table: one row per Appendix finding S1-S9 (fixed, deleted by the floor raise, or out of scope), with the probe command and output that back it.

### Nice to have
- A short "raising the floor" procedure note in the table header (it must not name the old floor), so the 2027 repeat follows the same steps.

## Implementation

### Module: compat-table
- **Location**: `skills/check-python-compat/references/compat-table.md`
- **Responsibility**: Version-compatibility ground truth for Python 3.11-3.15, consulted by the `check-python-compat` skill. Floor raised, 3.11 section deleted, 3.13 and 3.15 sections added, removed-API lists completed, header renewed.
- **Exports**: Markdown reference table (no code).

### Module: skill surfaces
- **Location**: `skills/check-python-compat/SKILL.md`, `README.md`, `CHANGELOG.md`
- **Responsibility**: Every place the floor leaks out of the table (frontmatter description, scope line, quick-ref table, README trigger row), plus the CHANGELOG entries. Must stay consistent with the corrected table.
- **Exports**: Markdown (no code).

### Dependencies
- compat-table: No dependencies (foundation). Docs-only change.
- skill surfaces: Depends on [compat-table] - quick-ref rows must match the corrected table.
- PRD 00007 runs after this PRD and builds `dev/bin/verify-compat` on the 3.11-3.15 matrix from the corrected table. This PRD changes no file under `dev/bin/`.

## Tasks

### Phase 0: Foundation
- [ ] Premise: Python 3.15.0 final has shipped; `uv run --python 3.15 python -V` prints 3.15.x; if not, stop and report - Acceptance: the command prints `Python 3.15.` plus a patch number (3.15.2 on 2026-12-10); on any other output the PRD stops, changes no file, and reports.
- [ ] Probe each claim this PRD adds, deletes or relabels with `uv run --python 3.1x` (3.11 to 3.15) on both sides of its boundary; no web fetch (depends on: premise) - Acceptance: a draft disposition table holds the probe command and its output for each of S1-S5 and S9 and for each name listed under Must have.

### Phase 1: Core
- [ ] Raise the table floor: retitle, relabel the 3.10 headers, delete the rows and blocks at or below the floor, renew the header (depends on: Phase 0) - Acceptance: `rg -n "3\.10|Added in 3\.11|isinstance\(list|LiteralString|4300|tomli|Safe patterns" skills/check-python-compat/references/compat-table.md` exits 1; on the table, `rg -c "October 2027"` and `rg -c "Verified against Python 3\.15"` each print 1 or more, `rg -c "docs\.python\.org/3/whatsnew/3\.1[2-5]\.html"` prints 4 or more, and `rg -c "peps\.python\.org/pep-0(594|696|705|742|758)"` prints 5 or more.
- [ ] Add the PEP 758 row, the "## Added in 3.13" section and the missing removals (depends on: floor raise) - Acceptance: on the table, `rg -c "PEP 758"` prints 1 or more; `rg -n "^## "` lists "Added in 3.13" after the 3.12 heading and before the 3.14 heading; `rg -F` finds each 3.13 name and each removal name listed under Must have.
- [ ] Add the "## Added in 3.15" section (depends on: floor raise) - Acceptance: `rg "^## Added in 3\.15" skills/check-python-compat/references/compat-table.md` hits; `rg -F` finds each 3.15 name listed under Must have.
- [ ] Update SKILL.md (frontmatter description, scope line, quick-ref) and the README trigger row (depends on: table tasks) - Acceptance: `rg -n "3\.10" skills/check-python-compat README.md` exits 1; `rg -n "tomli|datetime\.UTC|fromisoformat|isinstance\(list|Self|ExceptionGroup|TaskGroup|Pydantic" skills/check-python-compat/SKILL.md` exits 1; `rg -F "Fix for 3.11" skills/check-python-compat/SKILL.md` hits; `rg -F "python 3.11 compatible" README.md skills/check-python-compat/SKILL.md` hits in both files; `rg -F "except (ValueError, TypeError):" skills/check-python-compat/SKILL.md` hits, and `python3 -c "compile('try: pass\nexcept (ValueError, TypeError): pass', 'fix', 'exec')"` exits 0.
- [ ] Add the CHANGELOG entries and commit with the disposition table (depends on: all Phase 1 tasks) - Acceptance: `rg -n "check-python-compat" CHANGELOG.md` shows a Changed and a Fixed entry above the `## [0.2.0]` line; `git log -1 --format=%B` holds one disposition row for each of S1-S9.

## Success Criteria

- The table covers 3.11-3.15, and nothing under `skills/check-python-compat/` or in `README.md` names 3.10.
- PEP 758 is in the table with the right boundary and trap direction, and the SKILL.md quick-ref carries its parenthesized fix, which compiles.
- The "Added in 3.13" and "Added in 3.15" sections exist; each of their rows and each added removal is backed by a probe in the commit-body disposition table.
- Appendix S1-S5 and S9 each have a disposition (fixed, or deleted by the floor raise) in that table.
- The header names its sources, one URL per line, and its next expiry (3.11 EOL, October 2027).

## Appendix: Reconstructed findings (2026-07-08 audit)

The lost 00002 findings were reconstructed by a live audit against CPython 3.10.20-3.14.4 on 2026-07-08. The work session verifies this list against sources instead of re-deriving it. Line numbers are as of the audit date.

| # | Sev | Finding | Evidence | This PRD |
|---|-----|---------|----------|----------|
| S1 | HIGH | `isinstance(x, list[int])` flip attributed to 3.12; the flip is actually 3.11 (3.10 True, 3.11 False). Skill tells Claude a 3.11 break won't bite until 3.12. | live 3.10.20/3.11.15; `skills/check-python-compat/references/compat-table.md:85-87`, `skills/check-python-compat/SKILL.md:39` | yes |
| S2 | HIGH | PEP 758 row missing: unparenthesized `except A, B:` compiles on 3.14, SyntaxError on 3.13. Exact trap class the skill exists for. | live 3.13.13/3.14.4 | yes |
| S3 | HIGH | No "Added in 3.13" section at all - table jumps 3.12 to 3.14. typing.TypeIs/ReadOnly, PEP 696 defaults, `copy.replace()` pass the check while breaking on <=3.12. | live 3.12/3.13; `skills/check-python-compat/references/compat-table.md:100,141` | yes |
| S4 | MED | Int-str digit-limit row claims 3.10 "works"; 3.10.20 raises (backported since 3.10.7, 2022). Actively inverted. | live 3.10.20; `skills/check-python-compat/references/compat-table.md:43` | yes |
| S5 | MED | `LiteralString` 3.10 alternative says "not available"; `typing_extensions.LiteralString` imports fine on 3.10. | live; `skills/check-python-compat/references/compat-table.md:34` | yes |
| S6 | MED | pytest async-no-marker described as "silently not collected"; pytest >=8.4 (2025-06) fails it instead. | pytest 8.4.0 changelog; `skills/python-testing/SKILL.md:35` | no - python-testing skill, separate work |
| S7 | MED | Blanket coverage mandates ("target 80%", "80/90/100") contradict global `rules/testing.md` ("no blanket coverage target"). | `python-testing:8`, `rust-testing:8` | no - separate work |
| S8 | LOW | `.serena/` untracked, not in `.gitignore`. | `git status` | no - fixed directly, not PRD-worthy |
| S9 | LOW | check-python-compat quick-fix tomllib/tomli fallback is invalid syntax plus bare except, contradicts the table's own correct pattern. | `skills/check-python-compat/SKILL.md:36` | yes |
