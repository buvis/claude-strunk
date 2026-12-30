---
prd: docs/dev/project-management/prds/wip/00015-probe-compat-table-rows-v1.md
review: 1
date: 2026-12-30
head_sha: d35d286306020c5659c2d203b0a4a6ddc64c6b4a
codex_thread_id: 01a2c69d-f682-7853-92e2-b4a403a833b7
reviewers: alice,blake,bob
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
dispatch_rows:
  bob: d946eac5
---

# Review: 00015-probe-compat-table-rows-v1

Diff range: `7988ee7b3de4a9250f0143cf8d7c7afb2f332442..d35d286306020c5659c2d203b0a4a6ddc64c6b4a`

codex_rung_guard: not fired

route: alice kiro-cli claude-opus-5.5 effort high (agent review-opus-readonly-00015)
route: blake kiro-cli claude-opus-5.5 effort high (agent review-opus-blind-00015)
route: bob codex gpt-6.2-sol (codex-run.sh -y, ~/.codex/config.toml effort medium)
blind_isolation: prompt-and-directory

Run notes:

- Autopilot full lane, cycle 1, full review of `work_start_sha..HEAD`. Consensus engine `legacy`, doubt reviewer `codex`. No task has a codex implementor, so the guard did not fire and Eve did not run.
- Native Claude is held until 2027-01-03 10:00 Prague (`agent-off.mjs check claude claude-opus-5.5` exit 75). Copilot is held until 2027-01-01 01:00 (exit 75 for claude-opus-5.5, gpt-5.4 and gemini-3.1-pro-preview). The Anthropic lenses ran through Kiro CLI with `--model claude-opus-5.5 --effort high`. The model is pinned by the flag and the agent profile; no reviewer can confirm the effort from inside.
- Carl: no route. Copilot is held and no native `gemini` CLI is installed (`mise which gemini` fails). Carl did not run. The diff has no UI surface.
- Alice: the first dispatch could not read the staged inputs, because the Kiro read tool denies paths that `~/.gitignore_global` ignores (`docs/dev/tmp/`). That output is discarded (kept as `docs/dev/tmp/alice-raw-attempt1-00015-c1-20261230.txt`). The retry (one retry, `[RETRY] alice attempt 1/1`) read unchanged copies under `/tmp/strunk-00015-review-c1/`. Her profile denied `shellcheck`, `dev/bin/verify-compat` and `dev/bin/release-checks`.
- Blake got only his blind prompt (PRD, blind rubric, test-gate line) as text. He ran in `/tmp/strunk-00015-blind-c1`, a `git archive` of HEAD with `plans/`, `reviews/`, `designs/`, `autopilot/` and `meta/` removed, so neither the plan step 1 notes nor the review history reached him. His profile denies reads of the worktrees, the source repo, agent session stores and every `git` command.
- Bob got the inlined prompt (240308 bytes). Exit 0. His output keeps three "Cannot statically verify" lines despite the instruction (R17-R19); each is resolved below.
- Engram pack: ok. Mechanical checks: no `[MECH]` line (no Python test files changed). The fail-first replay did not run: the project has no pytest suite, so no `--replay-cmd` was passed.
- Consolidation: `consolidate_findings.py`, exit 0, N = 3 lenses.
- Plan step 1 lists three issues found before this review. All three were reproduced in this session and match R1 (reflowing the PEP 594 paragraph: exit 1 with false `names no table item` lines; a new module on a continuation line: exit 0), R3 (`/bin/bash` 3.2.57: `mapfile: command not found`, exit 127) and R2 (`wc -l` 1037). Alice, Bob and Blake (blind) found R1 on their own.
- After every reviewer finished, `git status` showed only the store files the stage step wrote.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/3] | 🟠 | PEP 594 items come from one physical line only: the regex is `^PEP 594 "dead battery" modules: (.*)$` with `re.M`, which never reads past the line break. The PRD says "one label per backticked token in the paragraph that starts `PEP 594 "dead battery" modules:`". So a module added on a wrapped continuation line gets no item and the gate stays green, which is the defect class this PRD exists to close. A reflow of the paragraph also reports false `names no table item` deletions for every module after the break. Read the whole paragraph, up to the next blank line, in source order, and add a crosscheck case for a wrapped line (the worktree plan step 1 already names this, unresolved) | dev/bin/verify_compat_probes.py:845 | 2 | ALICE, BLAKE, BOB |
| R2 | [2/3] | 🟡 | The file is 1,037 lines, over the 800-line limit (R13). The new `ASSERTIONS` entries and `EXEMPT_ITEMS` make up most of the growth. Move the item parser, the two validators and `EXEMPT_ITEMS` to a sibling module, keeping the scratch-copy injection tests working (the plan already names this, unresolved) | dev/bin/verify_compat_probes.py:820 | 4 | ALICE, BOB |
| R3 | [2/3] | 🟡 | The sweep uses `mapfile` with no "needs bash 4" statement and no version check. That breaks the repo's own shell-patterns ruling (skills/shell-patterns/SKILL.md:28). I ran it under `/bin/bash` (3.2) and it fails at once: `line 25: mapfile: command not found`, exit 127. Replace both `mapfile` calls with `while IFS= read -r` loops, as the other compat tests do to stay bash 3.2 safe | dev/tests/sweep-compat-table.test.sh:25 | 5 | ALICE, BOB |
| R4 | [2/3] | 🟡 | Simplification: `validate_against_compat_table` repeats the first-cell split of `parse_table_items` inline (`re.split(r"(?<!\\)\|", text.strip().strip("|"))[0].strip()`). The design's rule is "split and stripped exactly as in `parse_table_items`". Extract `_first_cell(line)` and call it from both places, so the two can never drift | dev/bin/verify_compat_probes.py:986 | 3 | ALICE, BOB |
| R5 | [1/3] | 🟡 | Phase 2 acceptance is not met. The spec says the worktree plan places the `facts checked` edit in `skills/check-python-compat/SKILL.md` with the attended release. The checkout has no `docs/dev/project-management/plans/next-*.md` file (a search with `--no-ignore --hidden` found none), and `skills/check-python-compat/SKILL.md` has no `facts checked` stamp. The four documentation-only exemptions therefore have no probe and no planned stamp, so invariant 1 stays unenforced for them. | docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:93 | Phase 2 / Record evidence | BLAKE |
| R6 | [1/3] | 🟡 | The baseline record says the `Deprecated in 3.12 (still works but warns)` heading is false for `typing.Hashable`, `typing.Sized`, `sys.last_type/value/traceback` and `shutil.rmtree(onerror=...)`, and that the `tarfile.extract()` row leaves out the 3.14 default change. These wrong rulings are written down only in an audit file. No PRD, backlog item or plan step tracks the attended table fix. | docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:130 | general | BLAKE |
| R7 | [1/3] | 🟡 | The project capsule says CI runs every `dev/tests/*.test.sh`, so the new sweep joins CI despite its one-time acceptance contract. | docs/dev/project-management/meta/project-capsule.md:48 | 5 | BOB |
| R8 | [1/3] | 🟡 | The sweep splits a first cell at its first pipe even when the pipe is escaped. It cannot delete a row with an escaped pipe in its label, though the gate lists that row. | dev/tests/sweep-compat-table.test.sh:50 | 5 | BOB |
| R9 | [1/3] | 🟡 | No regression fixture removes an assertion's `rows` key or assigns an existing row to an assertion with the wrong subject. Both diagnostic branches can regress while the supplied tests stay green. | dev/bin/verify_compat_probes.py:922 | 4 | BOB |
| R10 | [1/3] | 🟡 | The duplicate PEP 594 listing test discards the exit status and stderr. It passes if the command prints all 121 items and then exits nonzero, even though `--list-items` must exit 0. | dev/tests/verify-compat-table-crosscheck.test.sh:180 | 2 | BOB |
| R11 | [1/3] | ⚪ | The sweep's check "ran exactly as many cases as `--list-items` prints" can never fail. `cases` is incremented once per element of the same `--list-items` output before any `continue`, so it always equals `item_count`, and `item_count` comes from a second identical `--list-items` call. Either compare with a count from an independent source, or drop the second call and the check | dev/tests/sweep-compat-table.test.sh:87 | 5 | ALICE |
| R12 | [1/3] | ⚪ | `validate_row_coverage` puts out a `probe <id> has no rows list` line. That line does not use the `row[<section>|<label>]: <reason>` error format that the spec defines. | dev/bin/verify_compat_probes.py:921 | Phase 1 / validate_row_coverage | BLAKE |
| R13 | [1/3] | ⚪ | The `duplicate item` error is a rule that the spec does not list. It closes a real hole (the set-based key would otherwise hide a copied row), but it is extra behavior. | dev/bin/verify_compat_probes.py:940 | Phase 1 / validate_row_coverage | BLAKE |
| R14 | [1/3] | ⚪ | A row that names several symbols counts as probed when one assertion names one of them. For example, `sre_compile` covers the `sre_constants` and `sre_parse` row, `ast.Bytes` covers `ast.Num` and `ast.Str`, and `pkgutil.get_loader` covers `find_loader`. The other names in those rows stay unchecked. The baseline records this gap, but no PRD owns it. | dev/bin/verify_compat_probes.py:465 | Phase 1 / probes | BLAKE |
| R15 | [1/3] | ⚪ | The Risks section says to compare `time dev/bin/verify-compat` with the baseline once. The baseline records only the time before the change (0.786 s), and I found no time after the change. | docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:21 | general | BLAKE |
| R16 | [1/3] | ⚪ | I could not verify the exit criterion that `git diff --stat origin/master -- skills .claude-plugin hooks` is empty, or the claim that each new case fails at `9feb4a8`. A permission rule blocks every git command in this session, and I ran no tests. | N/A | Phase 2 | BLAKE |
| R17 | [1/3] | ⚪ | Cannot statically verify: the `typing.ByteString` probe expects a warning from 3.12 onward, while the project capsule says the measured warning began in 3.15. The green matrix summary does not resolve the discrepancy. | docs/dev/project-management/meta/project-capsule.md:37 | 3 | BOB |
| R18 | [1/3] | ⚪ | Cannot statically verify: the required fail-first replay against `7988ee7` and the separate padding-sensitive matcher replay. | N/A | 4 | BOB |
| R19 | [1/3] | ⚪ | Cannot statically verify: ShellCheck on the three changed shell scripts or the new gate's elapsed time against the recorded baseline. | N/A | general | BOB |
| R20 | [1/3] | ⚪ | A row with several names can be covered by one probe. The evidence record documents this limit, and PRD 00015 defines coverage per row. | docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:136 | 7 | BOB |

Verification in this session:

- R5 (Blake): false positive caused by the blind export. `docs/dev/project-management/plans/next-feature-compat-coverage.md` step 1 places the `facts checked` edit with the attended release. Its link names step 6 of the parent plan; that step is now step 4 ("Stamp compat exemption facts, verify delivery and release").
- R7 (Bob): false. `.github/workflows/lint.yml` runs a fixed list of test scripts, and `sweep-compat-table.test.sh` is not in it.
- R17 (Bob): `isinstance(b"", typing.ByteString)` under `simplefilter("always")` warns on 3.12.16, 3.13.18, 3.14.10 and 3.15.2 and not on 3.11.18. The probe is right; the capsule line describes attribute access.
- R18 (Bob): the build recorded the fail-first run against `7988ee7` (old gate exits 0 on the bug fixtures; 28 of 38 cases fail there).
- R19 (Bob): routed to verification (`checks-1.json`): `shellcheck` on the three changed test scripts. The `time dev/bin/verify-compat` part is not queued: command shape (it compares a time, not an exit code).
- R6 (Blake), discarded as single-voice, is still real: the baseline record's `## Table defects found` (four rows under a false "still works but warns" heading, the `tarfile.extract()` 3.14 default) has no tracker. This PRD may not edit `skills/`. Closeout action for the done session: in plan step 1, change the forward line's "step 6 of the parent plan" to step 4 and add the [table defects](../audit-results/compat-row-coverage-baseline.md#table-defects-found) to what that attended step carries.

## Alice

[ALICE] 🟠 PEP 594 items come from one physical line only: the regex is `^PEP 594 "dead battery" modules: (.*)$` with `re.M`, which never reads past the line break. The PRD says "one label per backticked token in the paragraph that starts `PEP 594 "dead battery" modules:`". So a module added on a wrapped continuation line gets no item and the gate stays green, which is the defect class this PRD exists to close. A reflow of the paragraph also reports false `names no table item` deletions for every module after the break. Read the whole paragraph, up to the next blank line, in source order, and add a crosscheck case for a wrapped line (the worktree plan step 1 already names this, unresolved) | File: dev/bin/verify_compat_probes.py:845 | Task: 2
[ALICE] 🟡 The file is 1,037 lines, over the 800-line limit (R13). The new `ASSERTIONS` entries and `EXEMPT_ITEMS` make up most of the growth. Move the item parser, the two validators and `EXEMPT_ITEMS` to a sibling module, keeping the scratch-copy injection tests working (the plan already names this, unresolved) | File: dev/bin/verify_compat_probes.py:820 | Task: 4
[ALICE] 🟡 The sweep uses `mapfile` with no "needs bash 4" statement and no version check. That breaks the repo's own shell-patterns ruling (skills/shell-patterns/SKILL.md:28). I ran it under `/bin/bash` (3.2) and it fails at once: `line 25: mapfile: command not found`, exit 127. Replace both `mapfile` calls with `while IFS= read -r` loops, as the other compat tests do to stay bash 3.2 safe | File: dev/tests/sweep-compat-table.test.sh:25 | Task: 5
[ALICE] 🟡 Simplification: `validate_against_compat_table` repeats the first-cell split of `parse_table_items` inline (`re.split(r"(?<!\\)\|", text.strip().strip("|"))[0].strip()`). The design's rule is "split and stripped exactly as in `parse_table_items`". Extract `_first_cell(line)` and call it from both places, so the two can never drift | File: dev/bin/verify_compat_probes.py:986 | Task: 3
[ALICE] ⚪ The sweep's check "ran exactly as many cases as `--list-items` prints" can never fail. `cases` is incremented once per element of the same `--list-items` output before any `continue`, so it always equals `item_count`, and `item_count` comes from a second identical `--list-items` call. Either compare with a count from an independent source, or drop the second call and the check | File: dev/tests/sweep-compat-table.test.sh:87 | Task: 5

Checks I ran: `dev/tests/verify-compat-table-crosscheck.test.sh` passed 38, failed 0, under both env bash and `/bin/bash` 3.2. `dev/tests/sweep-compat-table.test.sh` reported 102 deletions, 0 missed. `dev/tests/verify-compat-probes.test.sh` passed 30, failed 0. `--list-items` prints 102 items.

Checks that did not run: a permission rule blocked `shellcheck`, `dev/bin/verify-compat`, `dev/bin/release-checks` and the wrapped-line reproduction script. The 🟠 finding therefore rests on reading the code, not on a run.

Fail-first evidence against `7988ee7` (10 passed, 28 failed; the old gate exits 0 on the bug fixtures) is recorded in `docs/dev/project-management/autopilot/state.json`, not in the baseline record.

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
R13: fail

## Blake

[BLAKE] 🟡 Phase 2 acceptance is not met. The spec says the worktree plan places the `facts checked` edit in `skills/check-python-compat/SKILL.md` with the attended release. The checkout has no `docs/dev/project-management/plans/next-*.md` file (a search with `--no-ignore --hidden` found none), and `skills/check-python-compat/SKILL.md` has no `facts checked` stamp. The four documentation-only exemptions therefore have no probe and no planned stamp, so invariant 1 stays unenforced for them. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:93 | Task: Phase 2 / Record evidence
[BLAKE] 🟡 The baseline record says the `Deprecated in 3.12 (still works but warns)` heading is false for `typing.Hashable`, `typing.Sized`, `sys.last_type/value/traceback` and `shutil.rmtree(onerror=...)`, and that the `tarfile.extract()` row leaves out the 3.14 default change. These wrong rulings are written down only in an audit file. No PRD, backlog item or plan step tracks the attended table fix. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:130 | Task: general
[BLAKE] ⚪ `parse_table_items` reads PEP 594 modules only from the single line that starts with the marker (a `^...$` regex with `re.M`). The spec says "the paragraph", so a module on a wrapped continuation line would not become an item. Today the gate still fails if one is lost, because its probe or exemption goes stale, but a new module added on a continuation line would not be flagged as unprobed. | File: dev/bin/verify_compat_probes.py:843 | Task: Phase 0 / parse_table_items
[BLAKE] ⚪ `validate_row_coverage` puts out a `probe <id> has no rows list` line. That line does not use the `row[<section>|<label>]: <reason>` error format that the spec defines. | File: dev/bin/verify_compat_probes.py:921 | Task: Phase 1 / validate_row_coverage
[BLAKE] ⚪ The `duplicate item` error is a rule that the spec does not list. It closes a real hole (the set-based key would otherwise hide a copied row), but it is extra behavior. | File: dev/bin/verify_compat_probes.py:940 | Task: Phase 1 / validate_row_coverage
[BLAKE] ⚪ A row that names several symbols counts as probed when one assertion names one of them. For example, `sre_compile` covers the `sre_constants` and `sre_parse` row, `ast.Bytes` covers `ast.Num` and `ast.Str`, and `pkgutil.get_loader` covers `find_loader`. The other names in those rows stay unchecked. The baseline records this gap, but no PRD owns it. | File: dev/bin/verify_compat_probes.py:465 | Task: Phase 1 / probes
[BLAKE] ⚪ The Risks section says to compare `time dev/bin/verify-compat` with the baseline once. The baseline records only the time before the change (0.786 s), and I found no time after the change. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:21 | Task: general
[BLAKE] ⚪ I could not verify the exit criterion that `git diff --stat origin/master -- skills .claude-plugin hooks` is empty, or the claim that each new case fails at `9feb4a8`. A permission rule blocks every git command in this session, and I ran no tests. | File: N/A | Task: Phase 2

B1: pass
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
B16: fail
B17: pass
B18: pass
B19: pass

## Bob

[BOB] 🟠 The PEP 594 parser stops at the first newline. Reflowing the existing list after `audioop` reports false deletions, and appending a new module on a continuation line leaves the gate green. | File: dev/bin/verify_compat_probes.py:820 | Task: 2
[BOB] 🟡 The sweep calls `mapfile`, which is unavailable in the supported macOS Bash 3.2. The supplied passing run used the Bash on `PATH`. | File: dev/tests/sweep-compat-table.test.sh:25 | Task: 5
[BOB] 🟡 The project capsule says CI runs every `dev/tests/*.test.sh`, so the new sweep joins CI despite its one-time acceptance contract. | File: docs/dev/project-management/meta/project-capsule.md:48 | Task: 5
[BOB] 🟡 The sweep splits a first cell at its first pipe even when the pipe is escaped. It cannot delete a row with an escaped pipe in its label, though the gate lists that row. | File: dev/tests/sweep-compat-table.test.sh:50 | Task: 5
[BOB] 🟡 No regression fixture removes an assertion's `rows` key or assigns an existing row to an assertion with the wrong subject. Both diagnostic branches can regress while the supplied tests stay green. | File: dev/bin/verify_compat_probes.py:922 | Task: 4
[BOB] 🟡 The duplicate PEP 594 listing test discards the exit status and stderr. It passes if the command prints all 121 items and then exits nonzero, even though `--list-items` must exit 0. | File: dev/tests/verify-compat-table-crosscheck.test.sh:180 | Task: 2
[BOB] 🟡 The item parser and boundary checker duplicate the first-cell split and trim rules. Use one helper so both callers keep the same rule. | File: dev/bin/verify_compat_probes.py:966 | Task: 3
[BOB] 🟡 The probe file is 1,037 lines, above the repository's 800-line limit recorded in the worktree plan. | File: dev/bin/verify_compat_probes.py:1 | Task: general
[BOB] ⚪ Cannot statically verify: the `typing.ByteString` probe expects a warning from 3.12 onward, while the project capsule says the measured warning began in 3.15. The green matrix summary does not resolve the discrepancy. | File: docs/dev/project-management/meta/project-capsule.md:37 | Task: 3
[BOB] ⚪ Cannot statically verify: the required fail-first replay against `7988ee7` and the separate padding-sensitive matcher replay. | File: N/A | Task: 4
[BOB] ⚪ Cannot statically verify: ShellCheck on the three changed shell scripts or the new gate's elapsed time against the recorded baseline. | File: N/A | Task: general
[BOB] ⚪ A row with several names can be covered by one probe. The evidence record documents this limit, and PRD 00015 defines coverage per row. | File: docs/dev/project-management/audit-results/compat-row-coverage-baseline.md:136 | Task: 7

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
R13: fail

FIX:
- Wrapped PEP 594 lists — dev/bin/verify_compat_probes.py:820 — Read the full paragraph in source order. Test that reflow passes and that a new module on a continuation line fails.
- Bash 3.2 sweep failure — dev/tests/sweep-compat-table.test.sh:25 — Replace both `mapfile` calls with `read` loops over checked command output. Run the sweep under `/bin/bash` and the Bash on `PATH`.
- Sweep in CI — docs/dev/project-management/meta/project-capsule.md:48 — Give the sweep a filename outside the CI glob and update its invocation references.
- Escaped pipes in sweep labels — dev/tests/sweep-compat-table.test.sh:50 — Use the gate's first-cell parsing rule to identify the line to delete.
- Untested assertion errors — dev/bin/verify_compat_probes.py:922 — Add fixtures for a missing `rows` key and a wrong subject. Assert the exact diagnostics, including the uncovered-row error when applicable.
- Ignored listing status — dev/tests/verify-compat-table-crosscheck.test.sh:180 — Capture stderr and require exit 0 along with the expected listing.
- Duplicate first-cell parsing — dev/bin/verify_compat_probes.py:966 — Share the split and trim logic between the two validators.
- Oversize probe file — dev/bin/verify_compat_probes.py:1 — Move the row and exemption data into a companion module. Preserve the CLI and update scratch fixtures to copy the dependency.

VERIFY:
- Conflicting `typing.ByteString` evidence — Run `isinstance(b"", typing.ByteString)` in a fresh process with `DeprecationWarning` set to `always` on each of the five recorded uv-managed interpreters. Compare the warning results with the probe and the capsule.
- Fail-first evidence — Run crosscheck cases 1–4 and 8–11 against a scratch export of `7988ee7`. Run the no-padding case separately against the finished gate with the padding-sensitive matcher restored. Record each result.
- Shell lint and elapsed time — Run `shellcheck` on the three changed shell scripts. Run `time dev/bin/verify-compat` and compare the elapsed time with the 0.786 s baseline.

KNOWN:
- Multi-name rows — Individual name coverage is outside the PRD's row-level contract.

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

Verdict: 20 findings
Tests: 352 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0 at d35d286: lint-skills 15 skills 0 violations, check-catalog 15 skills 0 violations, verify-compat 85 assertions x 5 interpreters 0 failures, hooks.test.sh 40 passed, rulings.test.sh 244 passed; run separately: verify-compat-table-crosscheck.test.sh 38 passed, verify-compat-probes.test.sh 30 passed, sweep-compat-table.test.sh 102 deletions 0 missed under PATH bash and exit 127 under /bin/bash 3.2)
