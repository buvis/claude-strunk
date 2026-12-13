---
prd: docs/dev/project-management/prds/wip/00007-add-compat-verify-script-v1.md
review: 1
date: 2026-12-13
head_sha: 1b6f88f51faf6c0ac06f472f231c1dbc747fac25
codex_thread_id: 01a26f19-85ca-77e1-9c0e-cf0693c6f068
reviewers: alice,blake,bob,carl
agents:
  alice: available
  blake: available
  bob: available
  carl: available
dispatch_rows:
  bob: 916a6fc0
  carl: 024c7d0c
---

# Review: 00007-add-compat-verify-script-v1

Diff range: `3dec5b3f9d26f213f3c48bb76b4c2911d3718cee..1b6f88f51faf6c0ac06f472f231c1dbc747fac25`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 5 completed tasks
PRDs checked: 00007-add-compat-verify-script-v1

### Agent Status

- Alice: ✅ Available (consensus lens, legacy engine)
- Blake: ✅ Available (blind lens, PRD-only)
- Bob: ✅ Available (codex; doubt rubric D1-D5 + de-slop)
- Carl: ✅ Available (gemini via copilot backend)

Consolidation ran via `consolidate_findings.py` with no ledger (cycle 1, no settled decisions yet). It merged two row pairs after citation-suffix stripping: R1 (`verify-compat-probes.test.sh:598 ~ :32`) and R2 (`verify_compat_probes.py:538 ~ :463`).

**Decision-gate consolidation corrections.** `consolidate_findings.py` matches paraphrases on issue text plus file, so it left six pairs unmerged that are one defect each described in different words. The decision gate merged them by hand (its documented judgment call on issue text plus file), raising the surviving row's Consensus and Found By and discarding the duplicate with reason `merged into R{n}`:

- R10 (BOB) and R32 (CARL) → R1 (regression suite has no CI entry point), now three voices
- R9 (BOB) → R5 (no automated falsified-claim test), now two voices
- R16 (BOB) → R7 (added/removed probe factories duplicate each other), now two voices
- R15 (BOB) → R8 (unused `total_fail`, and the summary multiplies the matrix count), now two voices
- R21 (ALICE) → R11 (backport probes accept `side` and ignore it), now two voices
- R27 (BLAKE) → R19 (per-iteration `mktemp` with no EXIT trap), now two voices

Mechanical test checks: no `[MECH]` findings (no tautological test shapes detected; fail-first replay skipped, this repo ships no pytest suite).

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/4] | 🟡 | The new test file is not wired into CI. `.github/workflows/lint.yml` runs only `dev/tests/lint-skills.test.sh`, and `release-checks` does not run the new test. It is dead weight unless a human runs it. It also uses `declare -A`, which needs bash 4+ and breaks on macOS /bin/bash 3.2. Add a CI step, or fold its assertions into a path that already runs, and replace the associative arrays with per-version variables or temp files. | dev/tests/verify-compat-probes.test.sh:598 | 1 | ALICE, BOB, CARL |
| R2 | [2/4] | ⚪ | The runner catches only `AssertionError`. Any other exception in a probe, such as `ModuleNotFoundError` from `import typing_extensions` when the flag is missing, aborts the whole manifest with a bare traceback. The remaining claims never run, and the output has no `FAIL <id> (pyX.Y)` line. The new test at line 668 depends on this crash behaviour. Catch `Exception` per entry and emit a FAIL line naming the claim. | dev/bin/verify_compat_probes.py:538 | 1 | ALICE, BLAKE |
| R3 | [1/4] | 🟠 | The release gate never reads `compat-table.md`. Changing the PEP 758 row to claim Python 3.13 support leaves every probe green, so the exact error this PRD targets can still ship. Validate each probed row’s boundary against the manifest and test a table-only edit. | dev/bin/verify_compat_probes.py:457 | general | BOB |
| R4 | [1/4] | 🟡 | The FAIL-shape invariant check uses the regex `expected .+, got .+`, but nearly every real probe failure reads "expected X absent, found present". Only the SyntaxError probes use ", got". On a green run the check matches nothing, so it passes whatever the probes print. If a failure did occur, the check would reject the correct output of most probes. Align the regex with the real messages (`expected .+, (got|found) .+`), or change the probe messages to say "got". | dev/tests/verify-compat-probes.test.sh:713 | 1 | ALICE |
| R5 | [2/4] | 🟡 | No committed test covers the behaviour the script exists for (task 3, "detects a falsified claim"). That check was run by hand and reverted. Nothing automated shows that a flipped manifest entry makes `dev/bin/verify-compat` exit 1 and print `FAIL <id> (pyX.Y): ...`. Add a test that copies the probes file to a scratch dir, inverts one boundary (for example pep758-except-syntax), and asserts a non-zero exit plus the exact FAIL line. | dev/tests/verify-compat-probes.test.sh:1 | 3 | ALICE, BOB |
| R6 | [1/4] | 🟡 | The test at line 629 (py3.12 "clean run") is weak and redundant. Its own comment says it asserts only "exit 0, no FAIL", and test 4 at line 684 already covers exit 0 on every interpreter. The "near-miss claim" and ">=20 ok lines" tests restate the same output. Drop or merge them so each test fails on a distinct defect. | dev/tests/verify-compat-probes.test.sh:629 | 1 | ALICE |
| R7 | [2/4] | 🟡 | Simplification: `_hasattr_probe`/`_hasattr_removed_probe` and `_importable_probe`/`_importable_removed_probe` are mirror pairs that differ only in the expected side. Replace each pair with one factory taking `added=True|False`. The three syntax probes (pep758, pep695 alias, pep695 generic function) are byte-identical except for `src` and the message. Replace them with one `_compile_probe(src)`. The nine `_get_*` thunks can become a dotted-path string resolved with `importlib.import_module` plus `getattr`. This would cut about 150 lines without changing behaviour. | dev/bin/verify_compat_probes.py:84 | 1 | ALICE, BOB |
| R8 | [2/4] | 🟡 | Dead code in the driver: `total_fail` is accumulated every iteration but never read. The success message is only printed when `fail` is 0. Remove `total_fail` and `fail_count`, or print the failure total on exit 1. Also: the success summary labels the matrix-wide total as the per-interpreter count, so 33 claims print `165 assertions x 5 interpreters`. | dev/bin/verify-compat:42 | 2 | ALICE, BOB |
| R9 | [1/4] | 🟡 | The regression suite checks successful PEP 758 output on both sides and checks failure formatting only if a failure happens to appear. A probe that always succeeds passes both checks. In a scratch copy, invert the PEP 758 boundary and require both the driver and release preflight to exit 1 and print the exact claim, interpreter, expected result, and actual result. | dev/tests/verify-compat-probes.test.sh:145 | 3 | BOB |
| R10 | [1/4] | 🟡 | Neither CI nor release preflight invokes the new regression suite. The supplied green preflight covers the live matrix but does not exercise the suite’s assertions. Add a CI invocation for the regression suite. | .github/workflows/lint.yml:31 | 5 | BOB |
| R11 | [2/4] | 🟡 | Both backport probes ignore `side`, so moving their boundary from 3.11 to 3.12 leaves the matrix green. Both also let a missing `typing_extensions` escape as a traceback, which aborts the remaining probes. Honor the selected side and report an import failure through the runner’s claim-level diagnostic. | dev/bin/verify_compat_probes.py:151 | 1 | BOB, ALICE |
| R12 | [1/4] | 🟡 | The import probes treat every `ImportError` as proof that the target is absent. A module that exists but fails to import a dependency can therefore pass a removal check. Distinguish a missing target from a broken import and report the latter against its claim ID. | dev/bin/verify_compat_probes.py:83 | 1 | BOB |
| R13 | [1/4] | 🟡 | The coverage test sums successes across all five interpreters, so four distinct claims can satisfy the 20-assertion floor. Count distinct claim IDs on each interpreter and require at least 20 on each. | dev/tests/verify-compat-probes.test.sh:133 | 1 | BOB |
| R14 | [1/4] | 🟡 | The missing-backport test relies on the author’s environment and accepts any nonzero exit without the success marker. An unrelated launch error passes it. Make the dependency unavailable in a controlled fixture and require the specific backport failure while checking that later probes still run. | dev/tests/verify-compat-probes.test.sh:98 | 1 | BOB |
| R15 | [1/4] | 🟡 | The success summary labels the matrix-wide total as the number of assertions per interpreter, so 33 claims produce `165 assertions x 5 interpreters`. Report the per-interpreter count and remove the unused `total_fail` counter. | dev/bin/verify-compat:29 | 2 | BOB |
| R16 | [1/4] | 🟡 | The added and removed probe factories duplicate the same attribute and import checks, with the expected side reversed. Use one verb-named factory for each check type and pass the side on which the item should be present. | dev/bin/verify_compat_probes.py:69 | 1 | BOB |
| R17 | [1/4] | 🟡 | Replace 11 single-caller getter functions (_get_typing, _get_copy, etc.) with direct module references to eliminate 65 lines of indirection | dev/bin/verify_compat_probes.py:171 | 1 | CARL |
| R18 | [1/4] | 🟡 | Suppress expected deprecation warnings during probe execution to avoid noisy stderr pollution across all 5 interpreters | dev/bin/verify_compat_probes.py:8 | 1 | CARL |
| R19 | [2/4] | 🟡 | Single-tempfile allocation with EXIT trap instead of unmanaged per-iteration mktemp calls prevents leaked files on early termination | dev/bin/verify-compat:11 | 2 | CARL, BLAKE |
| R20 | [1/4] | ⚪ | The summary string hardcodes "5 interpreters". Use `${#versions[@]}` so adding 3.16 to `versions` keeps the message correct. | dev/bin/verify-compat:63 | 2 | ALICE |
| R21 | [1/4] | ⚪ | The probes `_probe_typing_extensions_typeis_backport` and `_probe_typing_extensions_readonly_backport` accept `side` but never use it. This is allowed by the design contract. The two probes are otherwise duplicates, so a shared `_typing_extensions_has(name)` helper would remove the repetition. | dev/bin/verify_compat_probes.py:223 | 1 | ALICE |
| R22 | [1/4] | ⚪ | The `release-checks` header comment still says "every skill ships a SKILL.md". It now also runs lint-skills and verify-compat, so update the comment. CI shellchecks only `dev/bin/lint-skills`, so `dev/bin/verify-compat` and the new test scripts are not linted. Add them to the shellcheck step. | dev/bin/release-checks:2 | 4 | ALICE |
| R23 | [1/4] | ⚪ | The scratch "green" case in the existing lint test now runs the full five-interpreter `verify-compat` inside `release-checks`. This makes `lint-skills.test.sh` slow and dependent on uv and the network, and it also depends on `tkinter` being present for the `tkinter.tix` probe. This is an accepted tradeoff for integration coverage, but note that it is now a hidden dependency of that test. | dev/tests/lint-skills.test.sh:129 | 4 | ALICE |
| R24 | [1/4] | ⚪ | Assertion count is 34, above the "~20-30" in the PRD. Not harmful, but over the stated range. | dev/bin/verify_compat_probes.py:237 | 1 | BLAKE |
| R25 | [1/4] | ⚪ | Failure line prints the claim id, interpreter and an "expected X, found Y" message. It does not print the table row, and "expected" and "actual" are not separate fields. This matches the spec loosely. | dev/bin/verify_compat_probes.py:467 | 1 | BLAKE |
| R26 | [1/4] | ⚪ | Driver uses repo-relative `dev/bin/verify_compat_probes.py`, so it only works from the repo root. `release-checks` is documented to run from the root, but a direct run from another directory fails. | dev/bin/verify-compat:14 | 2 | BLAKE |
| R27 | [1/4] | ⚪ | Driver passes `--with typing_extensions` on all five interpreters, not only on the probes that need it. The `mktemp` file is not removed if the run is interrupted (no trap). | dev/bin/verify-compat:13 | 2 | BLAKE |
| R28 | [1/4] | ⚪ | The nice-to-have "list table rows with no probe" is not implemented. The summary line on success is implemented. | dev/bin/verify-compat:29 | general | BLAKE |
| R29 | [1/4] | ⚪ | The 3.15 probes (frozendict, sentinel, TypeForm, profiling) pass today but assert pre-release interpreter facts. They may churn as 3.15 changes. | dev/bin/verify_compat_probes.py:425 | 1 | BLAKE |
| R30 | [1/4] | ⚪ | Task 5 requires a passing GitHub Actions run. The supplied result covers local release preflight. Check the `lint` workflow run for `1b6f88f` and confirm that `verify compat table` passed. | .github/workflows/lint.yml:31 | 5 | BOB |
| R31 | [1/4] | ⚪ | Rename probe helper factories to start with an action verb per project naming conventions | dev/bin/verify_compat_probes.py:83 | 1 | CARL |
| R32 | [1/4] | ⚪ | Newly added test script dev/tests/verify-compat-probes.test.sh is not executed in CI lint workflow | .github/workflows/lint.yml:28 | 5 | CARL |

## Alice

Consensus lens, implementation-aware. Alice could not execute `dev/bin/verify-compat` herself (warden blocked it as an unknown command), so her probe-correctness claims rest on the diff and the staged context's green gate result; she stated that limit explicitly. Her findings are rows R1, R2, R4-R8, R20-R23.

R1: fail
R2: fail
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

Blind lens, PRD-only. Blake ran the probe file directly on py3.11, py3.12 and py3.15 and saw all 34 assertions print `ok`; the driver itself was blocked by warden, and he did not run py3.13 or py3.14, nor the falsified-claim acceptance step. He confirmed the driver loop, the 100755 mode, the `release-checks` wiring, the CI step, 3.11 parseability, and that every assertion traces to a row in the compat table. His findings are rows R2, R24-R29.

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
B16: pass
B17: pass
B18: pass
B19: pass

### Doubt buckets (Bob)

FIX:
- Table edits bypass the gate — dev/bin/verify_compat_probes.py:457 — Validate probed row boundaries against the table and test a table-only edit.
- The PEP 758 test permits an always-successful probe — dev/tests/verify-compat-probes.test.sh:145 — Invert the boundary in a fixture and require exit 1 and the exact diagnostic from both entry points.
- The regression suite has no gate entry point — .github/workflows/lint.yml:31 — Invoke it in CI.
- Backport probes ignore their boundary and abort on a missing dependency — dev/bin/verify_compat_probes.py:151 — Honor the selected side and emit claim-level import failures.
- Broken imports can pass removal checks — dev/bin/verify_compat_probes.py:83 — Distinguish missing targets from failures inside an import.
- The coverage test counts repeated claims — dev/tests/verify-compat-probes.test.sh:133 — Enforce the distinct-claim floor on each interpreter.
- The missing-backport test accepts unrelated errors — dev/tests/verify-compat-probes.test.sh:98 — Control dependency availability and assert the specific failure and continued execution.
- The summary multiplies the matrix count again — dev/bin/verify-compat:29 — Report the per-interpreter count and delete the unused counter.
- Added and removed probe factories duplicate logic — dev/bin/verify_compat_probes.py:69 — Use one verb-named factory per check type with an explicit expected side.
- The regression suite fails under Bash 3.2 — dev/tests/verify-compat-probes.test.sh:32 — Use indexed arrays.

VERIFY:
- GitHub Actions acceptance — Check the `lint` workflow run for `1b6f88f` and confirm the `verify compat table` step passed. **Not queued: command shape** — the item names a workflow-run inspection, not one runnable project verification command, so no queue entry was written for it (row R30 carries it as an ordinary finding).

KNOWN:
- (none)

## Bob

Doubt lens (codex, static-only sandbox) plus de-slop. His findings are rows R1, R3, R9-R16, R30. No verification-check queue was written this cycle: his single VERIFY item names no runnable command (see the note above), so `00007-add-compat-verify-script-v1-checks-1.json` does not exist.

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

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

Frontend & design specialist, generalist here (gemini via the copilot backend). Carl executed the driver and both test scripts himself and cross-checked the compat table, the git file modes, `py_compile` and `shellcheck`. His findings are rows R17-R19, R31, R32.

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

Verdict: 32 findings
Tests: 24 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0; dev/tests/lint-skills.test.sh 13 passed; dev/tests/verify-compat-probes.test.sh 11 passed)
