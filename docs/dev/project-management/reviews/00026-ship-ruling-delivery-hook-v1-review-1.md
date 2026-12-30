---
prd: docs/dev/project-management/prds/wip/00026-ship-ruling-delivery-hook-v1.md
review: 1
date: 2026-12-30
head_sha: 411fe8588c0449138aeb10f5777b986b926e5eaa
codex_thread_id: 01a2c637-8cc2-7663-9ec8-2419feb93678
reviewers: alice,blake,bob,eve
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
  eve: available
---

# Review: 00026-ship-ruling-delivery-hook-v1

Diff range: `3e4c59a5f0ea57e4c5af5b831e7fb879229834e2..411fe8588c0449138aeb10f5777b986b926e5eaa`

codex_rung_guard: fired (1 codex-implemented task(s))

route: alice kiro-generic claude-opus-5.5
route: blake kiro-generic claude-opus-5.5
route: bob codex gpt-6.2-sol
route: carl gemini-run.sh/copilot gemini-3.1-pro-preview
route: eve kiro-generic claude-opus-5.5
blind_isolation: prompt-and-directory

Run notes:

- Standalone run (no `state.json`), lane `full`, consensus engine `legacy`, doubt reviewer `codex` (PRD frontmatter has no `doubt_reviewer`). The caller named the implementor as OpenAI Codex, so the codex guard fired and added Eve. The task count is 1 because the caller gave no count.
- Caller base `0ac54188`. `0ac54188..3e4c59a5` holds only already-merged PRDs (00018 v2, 00023 v2, 00021 v2, through merge `96874e9`) and plan text. The reviewed diff starts at `3e4c59a5`, the last commit before the build.
- The implementor left the build uncommitted. This session committed it unchanged as `411fe85` before staging, after `dev/bin/release-checks` passed on the dirty tree.
- No task files exist. The PRD phase boxes are not ticked. Plan step 1 is the build step. Tasks P0, P1, P2a and P2b in the findings are the PRD phase tasks.
- Native Claude (`claude -p`) failed the probe with "You've hit your weekly limit". The Copilot route failed with "exceeded your monthly quota". The Anthropic lenses therefore ran through Kiro CLI (`kiro-cli chat --no-interactive --model claude-opus-5.5 --effort high`), with temporary read-only agent profiles `review-opus-readonly` (Alice, Eve) and `review-opus-blind` (Blake). The model is pinned. The effort is the launch flag, and no reviewer could confirm it from inside. Eve's persona pins `fable`. The caller said to run Anthropic roles on Opus 5.5, so she ran on Opus 5.5.
- Blake got only his blind prompt (PRD, blind rubric, test-gate line), passed as text. His profile denies reads of `docs/dev/tmp`, the review and plan trees, the staged copies under `/tmp`, and every `git` command.
- Bob ran on codex with `-y` (agent Seatbelt session) and the inlined prompt (55019 bytes). The model and effort come from `~/.codex/config.toml` (`gpt-6.2-sol`, `medium`). Exit 0.
- Carl: `gemini-run.sh` exit 1, "Model gemini-3.1-pro-preview is not available", on the first run and on the one retry. A runtime failure, not exit 4. No native Gemini CLI is installed. Carl did not run, and no Carl output was consolidated.
- No engram pack this cycle (`(no pack available this cycle)`): a degraded review, not an invalid one. No mechanical test-check helpers ship with this package.
- Consolidation was model-side: `consolidate_findings.py` does not ship with this package. N = 4 lenses ran.
- After every reviewer finished, `git status` was clean. No reviewer changed the tree.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Found By |
|-----|-----------|----------|-------|------|----------|
| R1 | [4/4] | 🟡 Medium | State-failure test retries in a new directory, so it cannot detect consumed state, and no case fails the save after the lock is taken | dev/tests/delivery.test.sh | Alice, Blake, Bob, Eve |
| R2 | [3/4] | 🟠 High | `os.fchmod` does not exist on Windows before Python 3.13, so every Windows save raises; `mkstemp` already makes the file 0600 | hooks/deliver_rulings.py | Bob, Blake, Eve |
| R3 | [3/4] | 🟡 Medium | Temp fallback follows a symlinked state directory: the owner check, chmod 0700 and the state writes reach the link target | hooks/deliver_rulings.py | Bob, Blake, Eve |
| R4 | [3/4] | 🟡 Medium | `ensure_ascii=False` output on a non-UTF-8 stdout can leave partial JSON after state is saved | hooks/deliver_rulings.py | Alice, Bob, Eve |
| R5 | [3/4] | 🟡 Medium | No test delivers through the temp-directory fallback (mode, owner check, once-only) | dev/tests/delivery.test.sh | Bob, Blake, Eve |
| R6 | [3/4] | 🟡 Medium | Test-path detection lowercases directory names and file names; the PRD lowercases only the extension | hooks/deliver_rulings.py | Bob, Blake, Eve |
| R7 | [3/4] | 🟡 Medium | Once and agents cases differ from the Test Strategy: no Read start, fresh parent not called twice, no parent call in the agents' session | dev/tests/delivery.test.sh | Bob, Blake, Eve |
| R8 | [2/4] | 🟠 High | Hook crashes on import under Python 3.9 (`str \| None` annotation evaluated at def time), exits 1 on every file tool call, breaks fail open | hooks/deliver_rulings.py | Alice, Blake |
| R9 | [2/4] | 🟡 Medium | Concurrency test ignores worker exit statuses and does not compare the one payload with the expected context | dev/tests/delivery.test.sh | Alice, Bob |
| R10 | [2/4] | 🟡 Medium | Every exception is swallowed with no stderr diagnostic | hooks/deliver_rulings.py | Bob, Blake |
| R11 | [2/4] | ⚪ Low | invariants.md row 9 does not name `hooks/deliver_rulings.py`, and its title no longer matches AGENTS.md invariant 9 | docs/invariants.md | Blake, Eve |
| R12 | [2/4] | ⚪ Low | The Windows `msvcrt` branch is outside the spec and untested | hooks/deliver_rulings.py | Blake, Eve |
| R13 | [1/4] | 🟡 Medium | delivery.test.sh does not unset `STRUNK_NO_DELIVERY`/`STRUNK_NO_DOCTRINE`; an exported opt-out makes the gate fail | dev/tests/delivery.test.sh | Alice |
| R14 | [1/4] | 🟡 Medium | State directory is created twice (`state_directory` and `deliver`) | hooks/deliver_rulings.py | Alice |
| R15 | [1/4] | 🟡 Medium | `skills_for_path` builds a list and checks duplicates although the maps are disjoint | hooks/deliver_rulings.py | Bob |
| R16 | [1/4] | 🟡 Medium | The test substitutes the checkout path into shell source | dev/tests/delivery.test.sh | Bob |
| R17 | [1/4] | 🟡 Medium | The matcher assertion repeats the extraction guard | dev/tests/delivery.test.sh | Bob |
| R18 | [1/4] | 🟡 Medium | `python3 -I` of the delivery command is not tested (no planted sitecustomize case) | dev/tests/delivery.test.sh | Eve |
| R19 | [1/4] | 🟡 Medium | Test extras for `.css`/`.html`/`.vue` and none for `.sh`/`.bash` are not pinned | dev/tests/delivery.test.sh | Eve |
| R20 | [1/4] | 🟡 Medium | The dropped trailing newline of the last section is not pinned (`$(...)` strips it on both sides) | dev/tests/delivery.test.sh | Eve |
| R21 | [1/4] | 🟡 Medium | AGENTS.md Layout still says the SessionStart hook is the only code that runs in a user's session | AGENTS.md | Eve |
| R22 | [1/4] | 🟡 Medium | README does not say the delivery hook needs `python3` on PATH | README.md | Eve |
| R23 | [1/4] | ⚪ Low | `finally` unlinks the temp file after every successful replace | hooks/deliver_rulings.py | Alice |
| R24 | [1/4] | ⚪ Low | `expected_context` copies the hook's front-matter parsing; no literal header check | dev/tests/delivery.test.sh | Alice |

Doubt-lens VERIFY items (Eve), checked in this session:

- Concurrency without the lock: a scratch copy with `flock` removed gave nonempty counts `2 1 1 1 2 1 2 4 1 1` over 10 runs of 16 workers. The test catches a missing lock in 4 of 10 runs.
- Encoding repro: on macOS, `python3 -I` reports `utf-8` for stdout under `LC_ALL=en_US.ISO8859-1` and `LC_ALL=C`, so the partial-JSON case does not reproduce here. It stays a real risk where the stdout encoding is not UTF-8 (for example a Linux ISO-8859-1 locale).
- `msvcrt` branch: not run. No Windows host.
- Parent `agent_id`: the hooks reference (code.claude.com/docs/en/hooks, common input fields) says `agent_id` identifies the subagent the hook fires in. It does not document a `null` parent value. The PRD rule (absent means parent) stays.

## Alice

[ALICE] 🟠 Hook crashes on import under Python 3.9 (`str | None` without `from __future__ import annotations`), so every file tool call exits 1 | File: hooks/deliver_rulings.py:105 | Task: P1
[ALICE] 🟡 `ensure_ascii=False` output can break on a non-UTF-8 stdout after state is saved | File: hooks/deliver_rulings.py:198 | Task: P1
[ALICE] 🟡 delivery.test.sh does not unset STRUNK_NO_DELIVERY/STRUNK_NO_DOCTRINE as hooks.test.sh does | File: dev/tests/delivery.test.sh:5 | Task: P1
[ALICE] 🟡 State-failure test fails at mkdir and retries in a fresh directory; it cannot detect consumed state | File: dev/tests/delivery.test.sh:176 | Task: P1
[ALICE] 🟡 Simplification: state directory created twice | File: hooks/deliver_rulings.py:136 | Task: P1
[ALICE] ⚪ `finally` unlinks after every successful replace | File: hooks/deliver_rulings.py:162 | Task: P1
[ALICE] ⚪ `expected_context` copies the hook's parsing; add a literal header assertion | File: dev/tests/delivery.test.sh:29 | Task: P1
[ALICE] ⚪ Concurrency test does not compare the delivered output with the expected context | File: dev/tests/delivery.test.sh:159 | Task: P1

R1: pass
R2: fail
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

Full output: `docs/dev/tmp/alice-output-00026-c1-20261230.txt`.

## Blake

[BLAKE] 🟠 The hook does not always exit 0: `str | None` raises TypeError at import on Python 3.9 and older | File: hooks/deliver_rulings.py:105 | Task: Phase 1
[BLAKE] 🟡 The temp-directory fallback follows symlinks | File: hooks/deliver_rulings.py:74 | Task: Phase 1
[BLAKE] 🟡 No test delivers through the temp-directory fallback | File: dev/tests/delivery.test.sh:171 | Task: Phase 1
[BLAKE] 🟡 The state-failure retry test proves nothing about "save nothing" | File: dev/tests/delivery.test.sh:177 | Task: Phase 1
[BLAKE] ⚪ Test-path detection ignores case beyond the spec | File: hooks/deliver_rulings.py:48 | Task: Phase 1
[BLAKE] ⚪ The "once" case is not the specified sequence | File: dev/tests/delivery.test.sh:133 | Task: Phase 1
[BLAKE] ⚪ The fresh parent session is called once, not twice | File: dev/tests/delivery.test.sh:145 | Task: Phase 1
[BLAKE] ⚪ invariants.md row 9 does not name hooks/deliver_rulings.py | File: docs/invariants.md:17 | Task: Phase 2
[BLAKE] ⚪ Windows branches are not in the spec, and `os.fchmod` defeats them before Python 3.13 | File: hooks/deliver_rulings.py:7 | Task: Phase 1
[BLAKE] ⚪ Every exception is swallowed with no stderr line | File: hooks/deliver_rulings.py:186 | Task: Phase 1

B1: fail
B2: pass
B3: pass
B4: pass
B5: fail
B6: pass
B7: pass
B8: pass
B9: pass
B10: pass
B11: pass
B12: pass
B13: pass
B14: fail
B15: pass
B16: pass
B17: pass
B18: pass
B19: pass

Full output: `docs/dev/tmp/blake-output-00026-c1-20261230.txt`.

## Bob

[BOB] 🟠 Native Windows delivery fails because `os.fchmod` is Unix-only | File: hooks/deliver_rulings.py:155 | Task: P1
[BOB] 🟡 The temp fallback follows a pre-existing directory symlink | File: hooks/deliver_rulings.py:74 | Task: P1
[BOB] 🟡 Test-path matching folds case beyond the PRD's rule | File: hooks/deliver_rulings.py:44 | Task: P1
[BOB] 🟡 The broad exception handler silently discards operational failures | File: hooks/deliver_rulings.py:201 | Task: P1
[BOB] 🟡 Non-ASCII JSON to stdout can leave a partial response after the delivery is saved | File: hooks/deliver_rulings.py:190 | Task: P1
[BOB] 🟡 The suite never delivers a valid event with CLAUDE_PLUGIN_DATA unset | File: dev/tests/delivery.test.sh:161 | Task: P1
[BOB] 🟡 The once test omits the Read to Edit transition | File: dev/tests/delivery.test.sh:131 | Task: P1
[BOB] 🟡 The state retry test switches directory and does not cover a failed save | File: dev/tests/delivery.test.sh:175 | Task: P1
[BOB] 🟡 The concurrency test discards exit statuses and counts any nonempty output | File: dev/tests/delivery.test.sh:154 | Task: P1
[BOB] 🟡 The test runner interpolates the checkout path into shell source | File: dev/tests/delivery.test.sh:23 | Task: P1
[BOB] 🟡 The matcher assertion adds no separate failure case | File: dev/tests/delivery.test.sh:26 | Task: P1
[BOB] 🟡 The skill selector checks duplicates of disjoint maps | File: hooks/deliver_rulings.py:54 | Task: P1

R1: fail
R2: fail
R3: pass
R4: fail
R6: pass
R7: fail
R8: fail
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

Full output (with FIX/VERIFY/KNOWN): `docs/dev/tmp/bob-output-00026-c1-20261230.txt`.

## Eve

FIX items, one per finding: R18, R4, R3, R2, R5, R1, R19, R20, R7, R6, R21, R22 and R11 in the table above. VERIFY items: concurrency without the lock, the encoding repro, the `msvcrt` branch and the parent `agent_id` shape (results above). KNOWN: state saved before printing (PRD order), a corrupt state file ends delivery for that agent, state files accumulate (no pruning by design), an ancestor `test` directory marks every path (PRD rule), the PRD is still in `wip/`.

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

Full output: `docs/dev/tmp/eve-output-00026-c1-20261230.txt`.

## Carl

Carl: unavailable. `gemini-run.sh` exit 1 on the first run and on the retry: `Execution failed: Model "gemini-3.1-pro-preview" is not available.` Backend: copilot. No native `gemini` CLI.

## Dispositions (applied in the review session)

Standalone run: no tasks were written. The caller asked for confirmed in-scope findings to be fixed, so this session fixed them in one commit after the reviewers finished. Fail-first: the new `delivery.test.sh`, run against the hook at `411fe85`, fails the ASCII, test-path case, symlink and Python 3.9 checks (`/usr/bin/python3` 3.9.6 raises `TypeError` at import).

- Fixed: R8 (`from __future__ import annotations`; the test runs the hook on a Python older than 3.10 when the host has one), R2 (`os.fchmod` removed; `mkstemp` already makes the file 0600), R3 (`os.lstat` refuses a symlinked fallback; the test checks that the target keeps its mode and stays empty), R4 (default `ensure_ascii`, one write; the test requires ASCII-only stdout), R6 (literal test-path match; `Tests/` and `Test_` cases), R10 (one stderr line per exception, stdout stays empty; the hooks reference says Claude never sees stderr from a hook that exits 0), R14, R15.
- Fixed in the test: R1 (the same location is repaired and delivers; a save that fails after the lock, through a 0500 state directory, prints nothing and the repaired directory delivers), R5 (the temp fallback delivers once, mode 700), R7 (Read start, two edits, a later test file; the fresh parent is called twice; a parent call in the agents' session), R9 (5 rounds of 16, each worker's exit status, the payload compared), R13 (unset both opt-outs), R18 (planted `sitecustomize.py`), R19 (`tests/x.css|html|vue` and `tests/x.sh|bash`), R20 (no trailing newline), R24 (literal header, no front matter).
- Fixed in docs: R11 (row 9 keeps the AGENTS.md title and names both hook files and their tests), R21 (AGENTS.md Layout names both hooks), R22 (README says the hook needs `python3`; the hooks reference confirms that a hook that fails to start gives a non-blocking "hook failed" notice).
- Found in this session and fixed: `dev/tests/lint-skills.test.sh` failed 5 cases at `411fe85` because its scratch repo lacked `hooks/deliver_rulings.py` and a `delivery.test.sh` stub (CI runs this test). It now copies the hook, stubs the test, and checks that release-checks fails when `delivery.test.sh` fails. The CI shellcheck list now includes `dev/tests/delivery.test.sh`.
- Rejected: R16. The PRD requires the test to substitute the repo root for `${CLAUDE_PLUGIN_ROOT}` "as `dev/tests/hooks.test.sh` does".
- Dropped (low, style or no observed harm): R17 (the named matcher check is the Phase 1 acceptance item), R23 (the `finally` cleanup is correct), R12 (the `msvcrt` branch cannot be run here; with `fchmod` gone it is no longer dead by construction).
- Post-fix gate: `dev/bin/release-checks` exit 0 (delivery.test.sh 337 passed, 0 failed; hooks.test.sh 40; rulings.test.sh 244; verify-compat 43 x 5); `dev/tests/lint-skills.test.sh` 127 passed, 0 failed; check-catalog, verify-compat-probes and verify-compat-table-crosscheck tests exit 0; shellcheck clean on both changed test files.

Verdict: 24 findings
Tests: 426 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0 at 411fe85: verify-compat 43 assertions x 5 interpreters 0 failures, hooks.test.sh 40 passed, delivery.test.sh 142 passed, rulings.test.sh 244 passed)
