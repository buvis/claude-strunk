---
prd: docs/dev/project-management/prds/wip/00007-add-compat-verify-script-v1.md
review: 2
date: 2026-12-13
head_sha: 8b39fd7070d14e3d544d2f38b910a016a47d7f4b
codex_thread_id: 01a26f19-85ca-77e1-9c0e-cf0693c6f068
reviewers: alice,blake,bob,carl
agents:
  alice: available
  blake: available
  bob: available
  carl: available
dispatch_rows:
  bob: cc99f17f
  carl: 4cf10748
---

# Review: 00007-add-compat-verify-script-v1

Diff range: `1b6f88f51faf6c0ac06f472f231c1dbc747fac25..8b39fd7070d14e3d544d2f38b910a016a47d7f4b`

codex_rung_guard: not fired

pack: ok

## Review Summary

Reviewed: 8 completed tasks (incremental review of cycle-1 rework)
PRDs checked: 00007-add-compat-verify-script-v1

### Agent Status

- Alice: ✅ Available (consensus lens, legacy engine)
- Blake: ✅ Available (blind lens, PRD-only)
- Bob: ✅ Available (codex, resumed thread 01a26f19-85ca-77e1-9c0e-cf0693c6f068; doubt rubric D1-D5 + de-slop)
- Carl: ✅ Available (gemini via copilot backend)

Consolidation ran via `consolidate_findings.py` with `--ledger` and `--ledger-dismiss BLAKE`. It merged two row pairs after citation-suffix stripping: R1 (`dev/bin/verify-compat:17 ~ :18`) and R3 (`dev/tests/verify-compat-probes.test.sh:121 ~ :238`). Three Blake re-raises were auto-dismissed against the ledger (listed below).

Mechanical test checks: the tautological-shape scan covered 0 test functions (this repo's tests are bash, the scanner is Python-only); the fail-first replay was not run (no pytest replay command in this project). No `[MECH]` findings to absorb.

No verification-check queue was written: the doubt lens emitted `VERIFY: (none)`.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/4] | 🟠 | Table cross-check failures are invisible through `dev/bin/verify-compat`. The probe script prints them as `TABLE MISMATCH: ...` (and, see R6, again unprefixed). The driver surfaces only lines matching `^FAIL `. A table-only edit therefore makes the driver and `release-checks` exit 1 with no output naming the claim, so the PRD's "one line per failure: claim, interpreter, expected, actual" is not met for the exact scenario the cross-check targeted. Emit mismatches as `FAIL <id> (pyX.Y): ...` lines, or have the driver also surface `TABLE MISMATCH`. | dev/bin/verify-compat:17 | 6 | ALICE, BLAKE, BOB |
| R2 | [3/4] | 🟡 | The success summary still multiplies the matrix-wide total again. `total_ok` sums `: ok` lines across the five runs, so the line reads "170 assertions x 5 interpreters" when 170 already includes all five runs. The cycle-1 finding was only half-fixed: the rework removed `total_fail` but left the label. Print the per-interpreter count, or reword to "N assertion runs across 5 interpreters". | dev/bin/verify-compat:27 | 7 | ALICE, BLAKE, BOB |
| R3 | [2/4] | 🟡 | The rework adds three behaviors with no test that fails without them. (a) The runner now catches `Exception` and emits a claim-level FAIL line, but the existing missing-`typing_extensions` test accepts any nonzero exit with no `ok` line, so it passes with the old traceback too. (b) `_backport_probe` honoring `side` has no test. (c) The table cross-check is tested only through `--check-table-only`; nothing covers the real run path or the driver, which is why R1 slipped through. The falsified-claim test also runs the probe file directly, not `dev/bin/verify-compat` or `release-checks`, so the driver-level exit-1 plus FAIL-line behavior is still unasserted. | dev/tests/verify-compat-probes.test.sh:121 | 8 | ALICE, BOB |
| R4 | [2/4] | 🟡 | The cross-check test writes to a fixed, predictable path, `/tmp/vc-crosscheck-clean.out`, instead of its own `mktemp -d` scratch dir. Concurrent runs collide, and a pre-created symlink at that path would be followed. Reuse `scratch_dir` and an EXIT trap, as the sibling tests do. | dev/tests/verify-compat-table-crosscheck.test.sh:22 | 8 | ALICE, BOB |
| R5 | [1/4] | 🟠 | The table checker accepts any matching line under the expected version, including prose or a comment. A PEP 758 row moved to 3.13 still passes if a note under 3.14 mentions the same syntax. Match the actual row and reject conflicting boundaries. | dev/bin/verify_compat_probes.py:432 | 6 | BOB |
| R6 | [1/4] | 🟡 | The mismatch output filter in the runner is dead code, and mismatches print twice. `failures = list(table_errors)` holds the raw text with no `TABLE MISMATCH` prefix, so the final loop's `startswith("TABLE MISMATCH")` check never matches. Each mismatch prints once with the prefix and again unprefixed. Keep table errors in a separate list from probe failures, print each once, and set the exit code from both. | dev/bin/verify_compat_probes.py:480 | 6 | ALICE |
| R7 | [1/4] | 🟡 | The cross-check is not in the PRD. It adds `validate_against_compat_table`, the `--check-table-only` flag, the `VERIFY_COMPAT_TABLE_PATH` env override and `_BACKPORT_IDS` special-casing, plus a table parser and a second test file. | dev/bin/verify_compat_probes.py:24 | general | BLAKE |
| R8 | [1/4] | 🟡 | The new flag and env var go beyond the "no args" interface. The spec defines the probe file as a script invoked by the driver, and the driver as "no args". | dev/bin/verify_compat_probes.py:455 | 1 | BLAKE |
| R9 | [1/4] | 🟡 | Failure message wording is inconsistent. The `_hasattr_probe`, `_importable_probe` and `_backport_probe` messages use "found", while the compile and TypeVar probes use "got". The regression test's shape check requires `expected .+, got .+`, so a real hasattr-style failure would fail that check; it passes now only because no FAIL lines occur. | dev/bin/verify_compat_probes.py:66 | 1 | BLAKE |
| R10 | [1/4] | 🟡 | The release gate inherits `VERIFY_COMPAT_TABLE_PATH`, so a stale override can validate a different table while the checkout's table is wrong. Use the checkout-relative path in production and put fixture tables at that same relative path in scratch checkouts. | dev/bin/verify_compat_probes.py:455 | 6 | BOB |
| R11 | [1/4] | 🟡 | The new cross-check test and mutation helper invoke bare `python3`, adding a system-Python dependency to the CI regression steps. Run both through the existing uv-managed Python 3.11 entry point. | dev/tests/verify-compat-table-crosscheck.test.sh:22 | 6 | BOB |
| R12 | [1/4] | 🟡 | The backport factory now repeats the generic attribute probe's side and presence checks. Reuse the generic factory with `typing_extensions` as the lazy import target and retain the qualified name in diagnostics. | dev/bin/verify_compat_probes.py:109 | 6 | BOB |
| R13 | [1/4] | ⚪ | The cross-check is lenient. It passes when any section mentioning the subject has the matching boundary, and the fallback `subject in text` is a bare substring, so short names such as `imp` or `crypt` can match unrelated rows. Prefer a first-cell match on the table row. | dev/bin/verify_compat_probes.py:432 | 6 | ALICE |
| R14 | [1/4] | ⚪ | Two probes (`ast.Bytes` and `sqlite3.version`) emit `DeprecationWarning`s to stderr on a green run. Noisy but harmless. | dev/bin/verify_compat_probes.py:61 | 1 | BLAKE |
| R15 | [1/4] | ⚪ | Both dispatch logs record two terminal events each for Bob and Carl, with conflicting elapsed times for the same dispatch IDs. Keep one terminal event per dispatch in both logs. | docs/dev/project-management/autopilot/dispatch-metrics.jsonl:54 | general | BOB |

### Auto-dismissed (ledger)

- [BLAKE] 🟡 The manifest has 34 assertions against the spec's "~20-30". Many are removed-module and removed-API rows that the spec never asked for. The required PEP 758 and 3.13 probes are all present. | File: dev/bin/verify_compat_probes.py:132 — single-voice; the PRD states ~20-30 as an estimate, not a cap, and more coverage is not a defect
- [BLAKE] 🟡 The driver passes `--with typing_extensions` to every interpreter. The spec limits that to the backport probes. Running `uv run --python 3.11 dev/bin/verify_compat_probes.py` directly, as the Phase 1 acceptance criterion words it, fails the two backport probes. Only the driver and the tests pass the flag. | File: dev/bin/verify-compat:14 — single-voice; every dev/bin script in this repo is documented to run from the root
- [BLAKE] ⚪ The nice-to-have "list table rows that have no probe on success" is not implemented. This is optional. | File: dev/bin/verify-compat — single-voice; the PRD marks it nice-to-have, not required

## Alice

Six findings, listed above as R1, R2, R3, R6, R13 and the cross-check scratch-path row R4. Verified resolved from cycle 1: R1/R10/R32 (CI steps added, `declare -A` replaced with indexed arrays), R2 (`except Exception` per entry), R3 (cross-check exists, but see R1), R7/R16/R17/R31 (factories and thunks consolidated), R11 (backport probes honor `side`), R19 (single `mktemp` with EXIT trap), and the dead `total_fail`/`fail_count` removal. She could not run the new shell regression suites (warden blocked `dev/tests/verify-compat-table-crosscheck.test.sh` as an unknown command); her claims rest on the diff, direct `python3` runs of the probe script, and the staged gate result.

R1: fail
R2: pass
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

## Blake

Blind lens, PRD-only. Ten findings, of which three were auto-dismissed against the ledger (above). He confirmed: the driver ran green across 3.11-3.15 printing `0 failures`; `git ls-files -s` shows mode 100755 for the driver; `dev/bin/release-checks:11` calls the driver under `set -euo pipefail`; `.github/workflows/lint.yml:31` adds the verify-compat step; the probe file uses `compile()` strings for gated syntax with no pipes to `head`/`tail` and no system-Python dependency; the required PEP 758 and 3.13 probes are present and check both sides of each boundary; and the falsified-claim test covers the Phase 1 task. He found no secrets, auth or data-safety concerns.

B1: pass
B2: pass
B3: pass
B4: pass
B5: pass
B6: fail
B7: fail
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

Doubt lens (codex, resumed thread). Nine findings, listed above as R1, R2, R3, R4, R5, R10, R11, R12 and R15.

FIX:
- Prose can stand in for a moved table row — dev/bin/verify_compat_probes.py:432 — Match actual claim rows and reject conflicting boundaries.
- The driver hides table mismatches — dev/bin/verify-compat:18 — Forward the mismatch once and report table read failures through the same path.
- An inherited override can validate the wrong table — dev/bin/verify_compat_probes.py:455 — Use the checkout-relative table and mirror that layout in fixtures.
- The negative test bypasses both release entry points — dev/tests/verify-compat-probes.test.sh:238 — Assert exit 1 and a complete diagnostic from both scripts.
- The regression steps require system Python — dev/tests/verify-compat-table-crosscheck.test.sh:22 — Run the cross-check and mutation helper with uv-managed Python 3.11.
- The cross-check writes to a shared temporary path — dev/tests/verify-compat-table-crosscheck.test.sh:22 — Capture output in memory or use a private temporary directory.
- The summary counts the interpreters twice — dev/bin/verify-compat:27 — Label the count as a matrix total or print the per-interpreter count.
- The backport factory duplicates attribute checks — dev/bin/verify_compat_probes.py:109 — Reuse the lazy attribute factory and preserve qualified diagnostics.
- The dispatch logs duplicate terminal events — docs/dev/project-management/autopilot/dispatch-metrics.jsonl:54 — Keep one terminal event per dispatch in both logs.

VERIFY:
- (none)

KNOWN:
- (none)

R1: fail
R2: fail
R3: pass
R4: fail
R6: pass
R7: fail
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

Gemini via copilot backend. No issues found. He read the diff and context, ran the driver, all three regression suites and `release-checks` green, shellchecked the PRD's scripts clean, and compiled the probe file.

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

Verdict: 15 findings
Tests: 27 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0; dev/tests/lint-skills.test.sh 13 passed; dev/tests/verify-compat-probes.test.sh 12 passed; dev/tests/verify-compat-table-crosscheck.test.sh 2 passed)
