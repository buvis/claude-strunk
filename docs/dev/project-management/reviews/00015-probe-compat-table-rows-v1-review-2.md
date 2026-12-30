---
prd: docs/dev/project-management/prds/wip/00015-probe-compat-table-rows-v1.md
review: 2
date: 2026-12-30
head_sha: cea4bce6c9d49aeb62faa23bae3a64446e374a74
codex_thread_id: 01a2c69d-f682-7853-92e2-b4a403a833b7
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
dispatch_rows:
  bob: 92e278c1
---

# Review: 00015-probe-compat-table-rows-v1 (cycle 2)

Diff range: `d35d286306020c5659c2d203b0a4a6ddc64c6b4a..cea4bce6c9d49aeb62faa23bae3a64446e374a74`

codex_rung_guard: not fired

route: alice kiro-cli claude-opus-5.5 effort high (agent review-opus-readonly-00015)
route: blake kiro-cli claude-opus-5.5 effort high (agent review-opus-blind-00015)
route: bob codex gpt-6.2-sol (codex-run.sh -y, --resume-thread 01a2c69d-f682-7853-92e2-b4a403a833b7, ~/.codex/config.toml effort medium)
blind_isolation: prompt-and-directory

Run notes:

- Autopilot full lane, cycle 2, incremental review since cycle 1 `head_sha` d35d286 (rework commits d20a783, 94c238a, b4893f7, 5c88739, plus the review-state commit cea4bce). Consensus engine `legacy`, doubt reviewer `codex`. No task has a codex implementor, so the guard did not fire and Eve did not run.
- Routes checked with `agent-off.mjs check` before each dispatch: kiro claude-opus-5.5 exit 0, codex gpt-6.2-sol exit 0. Native Claude is held until 2027-01-03 10:00 Prague and Copilot until 2027-01-01 01:00 (both exit 75); neither was retried. The model is pinned by the flag and the agent profile; no reviewer can confirm the effort from inside.
- Carl: no route (Copilot held, no native `gemini` CLI). The diff has no UI surface.
- Alice read unchanged copies of the staged inputs under `/tmp/strunk-00015-review-c2/` (the Kiro read tool denies `docs/dev/tmp/`), plus the orchestrator's test logs there. First dispatch, exit 0, no retry. Her profile denied a fail-first replay against d35d286.
- Blake got only his blind prompt (PRD, blind rubric, test-gate line) as text, byte-identical to cycle 1 apart from the cycle id. He ran in `/tmp/strunk-00015-blind-c2`, a `git archive` of HEAD with `plans/`, `reviews/`, `designs/`, `autopilot/` and `meta/` removed. Exit 0, no retry.
- Bob got the inlined prompt (202003 bytes) and resumed his cycle 1 codex thread. Exit 0, no retry. No "Cannot statically verify" lines.
- Engram pack: ok. Mechanical checks: no `[MECH]` line (0 Python test files changed). No fail-first replay (no pytest suite, so no `--replay-cmd`). Checks queue `checks-1.json`: its one entry exited 0, so nothing carries forward. Bob's VERIFY bucket is empty, so no `checks-2.json`.
- Consolidation: `consolidate_findings.py`, exit 0, N = 3 lenses, with `--ledger ... --ledger-dismiss BLAKE`.
- `review-stage` gate line was `counts unavailable` (release-checks prints no summary line); `autopilot verify` gave the same (exit 3). The Tests line below is composed from the logged counts, as in cycle 1.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [1/3] | 🟡 | The Phase 2 acceptance says a worktree plan places the `facts checked` edit in `skills/check-python-compat/SKILL.md` with the attended release. This checkout has no `docs/dev/project-management/plans/` file. The skill also has no `facts checked` stamp. Eight exemptions that rest on a fact (4 documentation-only deprecations, 4 build-dependent modules) have no skill stamp and nothing in the repo that tracks one (invariant 1). | skills/check-python-compat/SKILL.md | Phase 2 task 5 | BLAKE |
| R2 | [1/3] | 🟡 | The PEP 594 parser still requires a space after the colon on the marker line. If the paragraph wraps immediately after the colon, it ignores every module and reports false deletions. | dev/bin/compat_table.py:24 | 8 | BOB |
| R3 | [1/3] | 🟡 | The gate now accepts wrapped PEP 594 lists, but the sweep deletes module tokens only from the marker line. Wrapping after `audioop` makes the gate pass and the sweep report misses for the continuation-line modules. | dev/tests/sweep-compat-table.test.sh:42 | 9 | BOB |
| R4 | [1/3] | 🟡 | The three new `--list-items` checks for wrapped paragraphs and heading boundaries discard the command's exit status. They can pass when the command prints the expected items and then exits nonzero. | dev/tests/verify-compat-table-crosscheck.test.sh:741 | 8 | BOB |
| R5 | [1/3] | 🟡 | The module split uses bare imports after modifying `sys.path`. Python can reuse a sibling already cached in `sys.modules`, so a second checkout loaded in the same process can silently use the first checkout's validators. The existing dual-load test uses identical sibling files and cannot detect that mix-up. | dev/bin/verify_compat_probes.py:26 | 8 | BOB |
| R6 | [1/3] | 🟡 | The split-module test duplicates the sibling copy loop even though the same test script now provides `copy_siblings`. Reuse the helper and keep the fixture failure diagnostic. | dev/tests/verify-compat-probes.test.sh:527 | 8 | BOB |
| R7 | [1/3] | 🟡 | The design still specifies a line-only PEP 594 parser and documents the pre-split module layout. PRD 00032 consumes that contract, so document paragraph boundaries and the public names re-exported by the entry point. | docs/dev/project-management/designs/00015-probe-compat-table-rows-v1-design.md:34 | 8 | BOB |
| R8 | [1/3] | ⚪ | The module docstring still says `--check-table-only` runs "the compat-table cross-check below". After the split, the cross-check and the row-coverage checks are in `dev/bin/compat_table.py`, so "below" now points to nothing in this file. Change it to name `compat_table.py`. | dev/bin/verify_compat_probes.py:9 | 8 | ALICE |
| R9 | [1/3] | ⚪ | The Phase 1 acceptance command `uv run --python 3.11 --no-project dev/bin/verify_compat_probes.py` prints `FAIL typing-extensions-typeis-backport` and `FAIL typing-extensions-readonly-backport` because `typing_extensions` is missing. `dev/bin/verify-compat` always passes `--with typing_extensions==4.16.0`, so the release gate does not hit this, but the acceptance as written is not met. | dev/bin/verify_compat_probes.py:202 | Phase 1 task 2 | BLAKE |
| R10 | [1/3] | ⚪ | A row coverage check counts a row as probed when an assertion names one of its symbols. The other symbols in that row (for example `ast.Constant.s` or `sre_parse`) can be deleted and the gate stays green. The baseline names this gap, but nothing tracks it. | dev/bin/compat_table.py:95 | general | BLAKE |
| R11 | [1/3] | ⚪ | The new logic lives in two sibling modules that the PRD's structure does not name (`dev/bin/compat_table.py`, `dev/bin/compat_probe_helpers.py`), re-exported through `verify_compat_probes.py`. The implementation also adds checks the spec does not list: a "duplicate item" error and a non-str reason check. Each is defensible and has tests, but each is a deviation. | dev/bin/compat_table.py:123 | general | BLAKE |
| R12 | [1/3] | ⚪ | A table with no `|---` separator line yields no items at all, because the parser stays in header state until the next non-`|` line. This matches the spec's definition of a data row, but rows added to such a table are never checked. | dev/bin/compat_table.py:77 | Phase 0 task 2 | BLAKE |

### Auto-dismissed (ledger)

- [BLAKE] 🟡 The table defects that the baseline found are recorded only in the audit file, with no PRD or issue to fix them. The skill still tells models that `typing.Hashable`, `typing.Sized`, `sys.last_type` and `shutil.rmtree(onerror=)` "still work but warn", and the evidence (C1 to C3) shows no warning on 3.11 to 3.15. The `tarfile.extract()` row leaves out the 3.14 change to the `data` filter default. AGENTS.md calls a wrong ruling the worst defect of the product. PRD 00032 covers the alternatives column, not these. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:130 — single-voice
- [BLAKE] ⚪ The Risks section says to compare `time dev/bin/verify-compat` with the baseline once. The baseline records only the before time (0.786 s for 43 assertions). There is no after time for the 85 assertions. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:20 — single-voice

Verification in this session (every row is single-voice Medium or Low):

- Cycle 1 R1-R4 are resolved. Alice and Bob confirm R1 (paragraph parser, crosscheck case 15), R2 (758/171/151 lines), R3 (no `mapfile`; the sweep ran under `/bin/bash` 3.2.57: 102 deletions, 0 missed) and R4 (`_first_cell`). Blake's run of the crosscheck and sweep also passed.
- R1 (Blake): false positive caused by the blind export, as in cycle 1. `plans/next-feature-compat-coverage.md` step 1 places the `facts checked` edit with the attended release.
- R2 (Bob): true, but it fails loud. A marker line that ends at the colon gives false deletion errors and a failing gate, never a silent pass. The cycle 1 regex had the same rule.
- R3 (Bob): true for a wrapped table only. The sweep is a one-time acceptance run on the real table, whose PEP 594 list is one line.
- R4 (Bob): true (`|| true` at crosscheck lines 741, 753, 789). Same class as cycle 1 R10, settled single-voice.
- R5 (Bob): true in principle. Only a process that loads two different checkouts hits it; no gate path does (Alice checked case 9).
- R9 (Blake): true and pre-existing. `uv run --python 3.11 --no-project dev/bin/verify_compat_probes.py` prints the same two `typing_extensions` FAIL lines at 7988ee7. `dev/bin/verify-compat` always passes `--with typing_extensions==4.16.0`. The PRD acceptance text omits that flag.
- R10, R11: settled in cycle 1 (multi-name rows R14/R20, extra checks R13).
- R6, R7, R8, R12: style, a stale design narrative and a hypothetical table shape. No wrong result.
- Auto-dismissed table defects (Blake): still real. The done session adds them to plan step 4 per the cycle 1 R6 closeout note.

## Alice

[ALICE] ⚪ The module docstring still says `--check-table-only` runs "the compat-table cross-check below". After the split, the cross-check and the row-coverage checks are in `dev/bin/compat_table.py`, so "below" now points to nothing in this file. Change it to name `compat_table.py`. | File: dev/bin/verify_compat_probes.py:9 | Task: 8

The cycle 1 findings are all resolved:
- **R1 (PEP 594 paragraph): resolved.** `_pep594_paragraphs` (dev/bin/compat_table.py:24) reads from the marker line to the first blank line, heading or end of text. New crosscheck case 15 covers five fixtures: a paragraph wrapped once, a paragraph wrapped twice, a module added on a continuation line (exactly one mismatch line), a token after a blank line, and a heading that ends the paragraph. The continuation-line fixture fails against the old per-line regex. The modules after the break would be dropped, so the output would not be the single expected line.
- **R2 (file size): resolved.** The files have 758, 171 and 151 lines. Probes case 13 checks the 800-line limit. `lint-skills.test.sh` and the crosscheck and probes scratch copies now copy both new sibling modules.
- **R3 (mapfile): resolved.** Both `mapfile` calls are now `while IFS= read -r` loops. The listing is captured first, so `set -e` still stops the sweep if the listing fails. Probes case 16 is a static check that fails against the old sweep. Per the orchestrator's evidence log, the sweep ran under `/bin/bash` 3.2 with 102 deletions and 0 missed.
- **R4 (shared first-cell split): resolved.** `parse_table_items` and `validate_against_compat_table` both call `_first_cell`.

Regression checks on the rework:
- The near-miss fixture in crosscheck case 8 now inserts a blank line. That matches the new paragraph rule and still tests the marker match.
- The real table has a blank line between the PEP 594 line and the `lib2to3` line, so `lib2to3` is not read as an item.
- Two copies of the probes file loaded in one process share the cached `compat_table` module. Crosscheck case 9 is not affected, because it reads only `ASSERTIONS` rows.
- `dev/bin` has no file with a stdlib module name, so the `sys.path.insert` shadows nothing. `__pycache__/` is in `.gitignore`.

I did not rerun the test suites. A permission rule blocked my fail-first replay against `d35d286`, so the claim that the new cases fail on the old code rests on reading the code. The pass counts come from the orchestrator's evidence logs (crosscheck 43, probes 37, sweep 102/0) and its `release-checks` exit 0.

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

Now the matrix on 3.11 and 3.15, and the probes test.
No Critical or High findings. The coverage gate does what the spec asks: every one of the 102 table items (83 rows, 19 PEP 594 modules) is probed or exempt, and both regression scripts pass when I run them. The open gaps are evidence and tracking, not wrong gate logic.

**What I ran myself:**
- `dev/tests/verify-compat-table-crosscheck.test.sh`: 43 passed, 0 failed. It covers every case that Phase 2 names.
- `dev/tests/sweep-compat-table.test.sh`: 102 deletions, 0 missed.
- The 3.15 matrix with `--with typing_extensions==4.16.0` prints no `FAIL`.
- The 3.11 matrix, run exactly as the spec writes it (no `typing_extensions`), exits 1 with 2 `FAIL` lines.

**What I could not run:** a permission rule blocked every `git` command, `dev/bin/release-checks` and `dev/bin/verify-compat`. So I did not check that each new case fails against the gate at `9feb4a8`. I also did not check that `git diff --stat origin/master -- skills .claude-plugin hooks` is empty. `verify-compat-probes.test.sh` passed only in the cycle's suite run; I did not run it myself.

[BLAKE] 🟡 The Phase 2 acceptance says a worktree plan places the `facts checked` edit in `skills/check-python-compat/SKILL.md` with the attended release. This checkout has no `docs/dev/project-management/plans/` file. The skill also has no `facts checked` stamp. Eight exemptions that rest on a fact (4 documentation-only deprecations, 4 build-dependent modules) have no skill stamp and nothing in the repo that tracks one (invariant 1). | File: skills/check-python-compat/SKILL.md | Task: Phase 2 task 5
[BLAKE] 🟡 The table defects that the baseline found are recorded only in the audit file, with no PRD or issue to fix them. The skill still tells models that `typing.Hashable`, `typing.Sized`, `sys.last_type` and `shutil.rmtree(onerror=)` "still work but warn", and the evidence (C1 to C3) shows no warning on 3.11 to 3.15. The `tarfile.extract()` row leaves out the 3.14 change to the `data` filter default. AGENTS.md calls a wrong ruling the worst defect of the product. PRD 00032 covers the alternatives column, not these. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:130 | Task: general
[BLAKE] ⚪ The Phase 1 acceptance command `uv run --python 3.11 --no-project dev/bin/verify_compat_probes.py` prints `FAIL typing-extensions-typeis-backport` and `FAIL typing-extensions-readonly-backport` because `typing_extensions` is missing. `dev/bin/verify-compat` always passes `--with typing_extensions==4.16.0`, so the release gate does not hit this, but the acceptance as written is not met. | File: dev/bin/verify_compat_probes.py:202 | Task: Phase 1 task 2
[BLAKE] ⚪ The Risks section says to compare `time dev/bin/verify-compat` with the baseline once. The baseline records only the before time (0.786 s for 43 assertions). There is no after time for the 85 assertions. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:20 | Task: general
[BLAKE] ⚪ A row coverage check counts a row as probed when an assertion names one of its symbols. The other symbols in that row (for example `ast.Constant.s` or `sre_parse`) can be deleted and the gate stays green. The baseline names this gap, but nothing tracks it. | File: dev/bin/compat_table.py:95 | Task: general
[BLAKE] ⚪ The new logic lives in two sibling modules that the PRD's structure does not name (`dev/bin/compat_table.py`, `dev/bin/compat_probe_helpers.py`), re-exported through `verify_compat_probes.py`. The implementation also adds checks the spec does not list: a "duplicate item" error and a non-str reason check. Each is defensible and has tests, but each is a deviation. | File: dev/bin/compat_table.py:123 | Task: general
[BLAKE] ⚪ A table with no `|---` separator line yields no items at all, because the parser stays in header state until the next non-`|` line. This matches the spec's definition of a data row, but rows added to such a table are never checked. | File: dev/bin/compat_table.py:77 | Task: Phase 0 task 2

B1: pass
B2: pass
B3: pass
B4: fail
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
B16: fail
B17: pass
B18: pass
B19: pass

## Bob

[BOB] 🟡 The PEP 594 parser still requires a space after the colon on the marker line. If the paragraph wraps immediately after the colon, it ignores every module and reports false deletions. | File: dev/bin/compat_table.py:24 | Task: 8
[BOB] 🟡 The gate now accepts wrapped PEP 594 lists, but the sweep deletes module tokens only from the marker line. Wrapping after `audioop` makes the gate pass and the sweep report misses for the continuation-line modules. | File: dev/tests/sweep-compat-table.test.sh:42 | Task: 9
[BOB] 🟡 The three new `--list-items` checks for wrapped paragraphs and heading boundaries discard the command's exit status. They can pass when the command prints the expected items and then exits nonzero. | File: dev/tests/verify-compat-table-crosscheck.test.sh:741 | Task: 8
[BOB] 🟡 The module split uses bare imports after modifying `sys.path`. Python can reuse a sibling already cached in `sys.modules`, so a second checkout loaded in the same process can silently use the first checkout's validators. The existing dual-load test uses identical sibling files and cannot detect that mix-up. | File: dev/bin/verify_compat_probes.py:26 | Task: 8
[BOB] 🟡 The split-module test duplicates the sibling copy loop even though the same test script now provides `copy_siblings`. Reuse the helper and keep the fixture failure diagnostic. | File: dev/tests/verify-compat-probes.test.sh:527 | Task: 8
[BOB] 🟡 The design still specifies a line-only PEP 594 parser and documents the pre-split module layout. PRD 00032 consumes that contract, so document paragraph boundaries and the public names re-exported by the entry point. | File: docs/dev/project-management/designs/00015-probe-compat-table-rows-v1-design.md:34 | Task: 8

R1: fail
R2: fail
R3: pass
R4: fail
R6: pass
R7: pass
R8: pass
R9: fail
R10: fail
R11: pass
R12: pass
R13: pass

FIX:

- Marker-only first line — dev/bin/compat_table.py:24 — Accept the marker ending at the colon and test a list that starts on the next line.
- Sweep misses wrapped modules — dev/tests/sweep-compat-table.test.sh:42 — Find the token across the full paragraph, remove exactly that token, and run the sweep against a wrapped fixture.
- Ignored listing failures — dev/tests/verify-compat-table-crosscheck.test.sh:741 — Capture status and require exit 0 alongside the expected output in each new listing check.
- Cached siblings cross checkouts — dev/bin/verify_compat_probes.py:26 — Resolve siblings from the entry point's directory for file-path imports. Test two copies with distinguishable validators in one process.
- Duplicate fixture setup — dev/tests/verify-compat-probes.test.sh:527 — Call `copy_siblings` and report a copy failure directly.
- Stale design contract — docs/dev/project-management/designs/00015-probe-compat-table-rows-v1-design.md:34 — Document the paragraph parser, sibling modules, and stable entry-point exports.

VERIFY:

- (none)

KNOWN:

- (none)

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

Verdict: 12 findings
Tests: 364 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0 at cea4bce: lint-skills 15 skills 0 violations, check-catalog 15 skills 0 violations, verify-compat 85 assertions x 5 interpreters 0 failures, hooks.test.sh 40 passed, rulings.test.sh 244 passed; run separately: verify-compat-table-crosscheck.test.sh 43 passed, verify-compat-probes.test.sh 37 passed, sweep-compat-table.test.sh 102 deletions 0 missed, each under bash 5.3.20 and /bin/bash 3.2.57; shellcheck on 4 changed test scripts exit 0)
