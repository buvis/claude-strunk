---
prd: docs/dev/project-management/prds/wip/00023-add-shell-patterns-skill-v2.md
review: 1
date: 2026-12-29
head_sha: a7a7e4faa3734b4d1e7037f0b6f564fc673c8989
reviewers: alice,blake,bob,eve
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
  eve: available
dispatch_rows:
  bob: null
  carl: null
---

# Review of PRD 00023 v2, cycle 1

Diff range: `9feb4a87d98323134ede7a935ce31281e78fb901..a7a7e4faa3734b4d1e7037f0b6f564fc673c8989`

codex_rung_guard: fired (4 codex-implemented task(s)); eve unavailable, doubt lens fell back to claude

## Review Summary

Two false successes require rework. All four reviewers also found a gap between the cleanup example and its test. Cycle 1 is below the cap of 2. No critical finding or prior settlement applies.

### Agent Status

The run used the full roster, the legacy consensus engine and pack `00023v2-c1`. The stage reported no errors. The review inputs included one additional resume event in each copy of the dispatch ledger. The retry for Alice used the committed diff.

- Alice used Kiro Sonnet 5.6 high, session `sess_93b339e4-084a-482d-8951-ac5605c59a07`. The first run (`sess_a81fcd5b-5c7b-42bc-84b8-a4f54c561963`) lacked context because Kiro denied reads under the ignored scratch directory. The retry received the review inputs directly with the same read permissions.
- Blake used Kiro Sonnet 5.6 high, session `sess_c38cd30f-8a21-49ce-aae9-8a86b71e42d5`. Copilot rejected the first request with monthly quota error 402. Both requests used only the stdout of `prepare.py resume --blind`. The read-only source snapshot excluded Git history and development records. The tool trace confirms independent source reads. No implementation context or other reviews loaded.
- Bob used the isolated native OpenAI reviewer `/root/bob`, GPT-6.3 Astra high, with the full static prompt. The CLI recursion guard closed row `a2740085` with exit 3. No CLI thread exists.
- Carl was unavailable. The nested Gemini dispatcher refused row `b6e71f93` with exit 3 before inference. No retry through a blocked route, UI verdict or batch latch. Both CLI rows already have terminal records.
- Eve's Fable 5 requests failed on Copilot and Kiro because neither offered that model. The substitute used the identical static Bob prompt through Kiro Opus 5.5 high in session `sess_a95b51aa-f12c-41be-ace9-348b6233aaa6`. The raw issue prefix comes from that prompt. The consolidation attributes this voice to Eve.
- Kiro reported the named models and high effort. Alice and both doubt reviewers returned all 12 consensus verdicts. Blake returned 19 blind verdicts. Both doubt reviewers returned D1 through D5 and all three buckets. Raw logs and prompts use the suffix `00023v2-c1` under `docs/dev/tmp/`.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [4/4] | 🟡 | The combined trap can drift from line 24. Check that the fixed owned.sh trap matches the finished.sh trap with the documented cleanup clause immediately after status capture. Reuse the status trap and clause in the text checks. | dev/tests/rulings.test.sh:241 | 2 | ALICE, BLAKE, BOB, EVE |
| R2 | [1/4] | 🟠 | A computed early exit marks completion before expanding "$status". An unset status then returns success on Bash 3.2. Expand it before marking completion. Bind the example to fixed unset, zero and nonzero probes on both shells. Keep line 24, probes and changelog together. | skills/shell-patterns/SKILL.md:24 | 2 | BLAKE |
| R3 | [1/4] | 🟠 | The endless-read check accepts 0:y even when its helper fails or times out after printing. Require both a zero helper status and the expected output. | dev/tests/rulings.test.sh:152 | 2 | BOB |
| R4 | [2/4] | ⚪ | The stdout check for inherited cleanup cannot fail. | dev/tests/rulings.test.sh:259 | 2 | BLAKE, EVE |
| R5 | [1/4] | ⚪ | The harness has its own cleanup-only trap outside the shell section. | dev/tests/rulings.test.sh:11 | general | BLAKE |
| R6 | [1/4] | ⚪ | The blind review had no shell or test results. | N/A | general | BLAKE |
| R7 | [1/4] | ⚪ | The recorded test revision predates the review head. | N/A | general | EVE |
| R8 | [1/4] | ⚪ | Line 24 is long and refers to the existing temporary directory rule. | skills/shell-patterns/SKILL.md:24 | 4 | EVE |
| R9 | [1/4] | ⚪ | Dispatch metrics appear in two files. | docs/dev/project-management/autopilot/dispatch-metrics.jsonl:304 | general | EVE |
| R10 | [1/4] | ⚪ | The sentinel and path checks are redundant for a print-only fixture. | dev/tests/rulings.test.sh:267 | 2 | EVE |
| R11 | [1/4] | 🟡 | The runner extracts the status trap twice. | dev/tests/rulings.test.sh:390 | 2 | BOB |

## Verification and decisions

The consolidator returned eight rows. It grouped four distinct test observations by file. The table restores those distinctions and merges the duplicate stdout report. R2 and R3 rose from medium to high after direct reproduction. Both hide failure on a required path. R1 through R3 are bounded follow-up fixes. No original task needs a full repeat.

The Python scanner detected no test functions in this shell change. It skipped replay. The build record covers the print-only regression and Pat corrections. Separate print-only runs at the reviewed revision confirmed the following results.

- R1 passed 90 checks in both the control and the reordered fixture. Removing the combined completion check failed the unfinished case on each shell.
- R2 printed an unbound diagnostic but returned success on system Bash. Capturing the value first gave 1 for unset, 0 for zero and 3 for three on both shells.
- R3 passed all four read checks after the endless case printed its expected output and exited 3. It also passed after a one-second test timeout raised TimeoutExpired.
- R7 was not queued: command shape. A revision comparison is an inspection. The coordinator ran `git diff --name-only 7beaa4c a7a7e4f -- skills dev CHANGELOG.md` and got no paths. The complete comparison showed only dispatch records and project notes. Neither conditional rerun applied.

- R1 Fix. All four reviewers found this. Moving the clause after the guard passed 90 checks.
- R2 Fix. The print-only reproduction returned 0 on Bash 3.2 and 1 on PATH Bash. The PRD requires nonzero on both.
- R3 Fix. An exit 3 and a timeout both passed the endless-input check after the expected output. This defeats the check for termination.
- R4 Discard. A print-only inherited path in the normal case failed this check on both shells.
- R5 Discard. Single voice. The harness setup predates this change and falls outside the specified shell section. Verification rejects missing summaries.
- R6 Discard. Single voice. The PRD-only review intentionally excluded test evidence. The coordinator checked the build record.
- R7 Discard. Single voice. Git shows only store changes between these revisions. The verification applies.
- R8 Discard. Single voice. The PRD requires a single changed line and separate ownership of cleanup.
- R9 Discard. Single voice. Autopilot maintains the ledger mirror by design.
- R10 Discard. Single voice. The PRD requires both checks. A fixture that retains the inherited path fails the inequality.
- R11 Discard. Single voice. The shared extraction in R1 already covers this suggestion.

### Rework task 5

Ivan (`/root/ivan5`, native OpenAI GPT-6.2 Sol high) changed the shell checks in `fdac095`. No new assumptions. Pat (Kiro Claude Sonnet 5.6 high, session `sess_c30af7ed-4eb7-46f3-896c-35c07717a4cd`) closed R1 and R3 with no new findings. The last configuration before the response selected high effort. Pat had no tool calls.

- The control passed 91 trap checks and four read checks. Swapping the two trap clauses failed the placement check. A helper that printed the expected line and then exited 3 or timed out failed the endless-read check. These three mutations passed before the change.
- `bash dev/tests/rulings.test.sh` reported 172 passed, 0 failed, 0 skipped. ShellCheck and `git diff --check` exited 0.
- 5: style_gate: clean, split_hygiene: skipped:no-tests. The diff had no Python files. The test-only rule skipped self-deslop. Pat ran under the rework rule.

### Rework task 6

Tess (`/root/tess6`) and Ivan (`/root/ivan6`) used separate native OpenAI GPT-6.2 Sol sessions at high effort. Pat used Kiro Claude Sonnet 5.6 at high effort in `sess_96a79b87-1cc9-4fce-b95b-5271cd4b81a8`. The stream confirmed the model and effort before output. Pat made no tool calls and closed R2. The dispatch ledger records all three sessions.

- The new runner rejected the prior ruling with 181 passed, 1 failed and 0 skipped. The scanner recognized no Bash tests. Manual review confirmed the values, diagnostic and whole-ruling check.
- Restoring only the old early exit in the print-only fixture gave `FAIL: /bin/bash rejects the unbound variable for computed-unset`. System Bash 3.2.57 printed the diagnostic but returned 0. With the new order, both 3.2.57 and PATH Bash 5.3.20 returned 1 for unset, 0 for zero and 3 for three. Both scratch runs preserved the sentinel.
- Commit `abc5d5f` contains the probes, the line 24 correction and the changelog. With inherited values, the narrow run passed 182 checks with no skips. Pat suggested naming the third argument to `check_exit`. The call sites give the expected status or variable name. This readability suggestion needs no change.
- 6: style_gate: clean, split_hygiene: skipped:no-tests. No Python paths changed. The Sonnet tier excludes Devon. The ten net added lines fall below the self-deslop threshold. No new assumptions. Task 4 already covered the blank-line case in the v2 assumption ledger.
- At `abc5d5f`, Autopilot recorded `python3 -IB docs/dev/tmp/verify-00023.py` with 201 passed, 0 failed and 0 skipped (19 hook checks and 182 ruling checks). All 43 compatibility assertions passed on each of five interpreters. Both ShellCheck commands exited 0. The four other CI scripts passed 126, 136, 22 and 6 checks.

## Alice

[ALICE] 🟡 The combined cleanup trap in `owned.sh` is not bound to the skill. Only the hand-typed `guard` literal (dev/tests/rulings.test.sh:400) is compared with the advice, so changing the placement in both the skill and that literal leaves every `check_owned` behavior check green. Put the fragment `cleanup || [ "$rc" -ne 0 ] || rc=1` in one variable and use it in `guard`. Then assert that the `owned.sh` trap line equals the `finished.sh` trap line with that fragment inserted after `rc=$?; `. | File: dev/tests/rulings.test.sh:241 | Task: 2

R1: pass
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

[BLAKE] 🟡 The advised early exit `finished=1; exit "$status"` marks completion before it expands `status`. If `status` is unbound on bash 3.2, the guard is already set and the script should exit 0, which breaks "an unset variable gives nonzero". Assigning `rc=$status` before `finished=1` closes the gap, and no probe covers this case (found by reading the code, not reproduced) | File: skills/shell-patterns/SKILL.md:24 | Task: 2
[BLAKE] 🟡 The combined cleanup trap in `owned.sh` is typed separately and never compared with the skill's trap plus its insert instruction. The fixture can drift from the advice while every check passes, so "Bind the examples to the skill text" is only partly met | File: dev/tests/rulings.test.sh:241 | Task: 2
[BLAKE] ⚪ The check "leaves inherited storage alone" cannot fail as written. `finished.sh` has no cleanup stand-in and never writes to stdout, so `trap-output` is always empty; only the `owned.sh` checks and the final sentinel check exercise ownership | File: dev/tests/rulings.test.sh:259 | Task: 2
[BLAKE] ⚪ The test script uses the unguarded EXIT trap that the skill warns about. On a host where `env bash` is 3.2, an unbound variable partway through should exit 0 and let `release-checks` pass without a summary line | File: dev/tests/rulings.test.sh:11 | Task: general
[BLAKE] ⚪ This session had no shell, so I ran no tests, `shellcheck`, `release-checks`, fail-first run or scratch-copy inversions, and no test-gate result was supplied. The verdicts below come from reading the code only | File: N/A | Task: general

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
B14: pass
B15: pass
B16: pass
B17: pass
B18: pass
B19: pass

## Bob

[BOB] 🟡 The endless-read check accepts `0:y` even if the timed subprocess subsequently fails or times out. Check the helper's exit status as well as its output. | File: dev/tests/rulings.test.sh:152 | Task: 2
[BOB] 🟡 The combined trap is independent of the text check. Moving cleanup after the completion guard in `owned.sh` preserves every tested result while violating the documented insertion point. Compare the combined fixture with the status trap plus the documented cleanup clause. | File: dev/tests/rulings.test.sh:241 | Task: 4
[BOB] 🟡 The status trap is extracted twice. Store it once and reuse it for the diagnostic, whole-ruling comparison and combined fixture check. | File: dev/tests/rulings.test.sh:390 | Task: 2

FIX:
- Endless-read status is discarded — dev/tests/rulings.test.sh:152 — Capture output and status separately. Require zero status and `0:y`. Confirm a fixture that prints `0:y` then exits 3 fails.
- Combined trap placement can drift — dev/tests/rulings.test.sh:241 — Compare the literal `owned.sh` trap with the status trap after inserting the shared cleanup clause immediately after status capture. Move the clause after the guard in scratch to prove failure.
- Duplicate trap extraction — dev/tests/rulings.test.sh:390 — Assign the `rg` result once and reuse it without removing either diagnostic.

VERIFY:
- (none)

KNOWN:
- (none)

R1: fail
R2: fail
R3: pass
R4: pass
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

## Eve

[BOB] 🟡 The combined trap in `owned.sh` is typed by hand and is not bound to the skill text. The whole-ruling check pins the literal `guard` sentence, but nothing checks that the `owned.sh` trap equals the `finished.sh` trap with `cleanup || [ "$rc" -ne 0 ] || rc=1` inserted right after `rc=$?`. If the fixture drifts, for example with the guard moved after the finished check, the combined matrix tests advice that the skill does not give. | File: dev/tests/rulings.test.sh:241 | Task: 4
[BOB] ⚪ Some checks cannot fail as written. The sentinel check and the "excludes inherited storage" path inequality are constant: all cleanup only prints, and the template `$PWD/owned.XXXXXX` can never equal `$shell_dir/caller storage`. The PRD requires both, and `cmp -s owned-path trap-output` already detects cleanup of the wrong path. | File: dev/tests/rulings.test.sh:267 | Task: 2
[BOB] ⚪ In `check_exit`, "leaves inherited storage alone" can only fail if someone edits `finished.sh`, because that script never reads `tmp_dir`. The real guard is the "no `rm` in the ruling" text check together with the trap binding. | File: dev/tests/rulings.test.sh:259 | Task: 2
[BOB] ⚪ The test gate reused results from 7beaa4c, but the reviewed head is a7a7e4f. Nothing shows that the commits between them leave the skill, the tests and the changelog unchanged. | File: N/A | Task: general
[BOB] ⚪ Line 24 is now one bullet of about 650 characters and 11 sentences. It describes the combined trap indirectly ("use the deletion command from the `mktemp -d` rule"), so a reader must assemble the trap in their head. | File: skills/shell-patterns/SKILL.md:24 | Task: 4
[BOB] ⚪ `autopilot/dispatch-metrics.jsonl` and `autopilot/ledger/dispatch-metrics.jsonl` receive identical appends (same blob before and after). This duplication comes from the existing tooling and was already there. | File: docs/dev/project-management/autopilot/dispatch-metrics.jsonl:304 | Task: general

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

FIX:
- The `owned.sh` combined trap is not bound to the skill's guard instruction. Location: dev/tests/rulings.test.sh:241. Fix: after the `guard` text check, build the expected trap from the `finished.sh` trap by inserting the guard text after the first `rc=$?; `. Then compare it with `"$(rg '^trap ' owned.sh)"` in a new check named, for example, "owned.sh combines the cleanup guard as the skill states".

VERIFY:
- The reused test results (7beaa4c) must apply to the reviewed head (a7a7e4f). Check: run `git diff --name-only 7beaa4c a7a7e4f -- skills dev CHANGELOG.md` and expect empty output. If the output is not empty, rerun `dev/bin/release-checks` and `shellcheck dev/tests/rulings.test.sh` at a7a7e4f.

KNOWN:
- The sentinel check and the path inequality are constant. The PRD requires a disposable sentinel with print-only cleanup and requires that the owned path differs from the caller's. `cmp -s owned-path trap-output` carries the real detection.
- The `check_exit` stdout check is constant for the fixed fixture. It was the discriminator in the v1 replay. The "no `rm`" text check and the trap binding guard against the advice drifting back, so it is redundant but harmless.
- Line 24 is long and indirect. The PRD limits the change to that one line and forbids deletion in the generic example (the test bans `rm` in the ruling), so a literal combined trap with `rm` would break a stated requirement.
- The two dispatch-metrics files are duplicates. Autopilot tooling writes them, the duplication predates this change, and it is outside the scope of this PRD.

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

Verdict: 11 findings
Tests: 190 passed, 0 failed, 0 skipped (reused from last-verification.json at 7beaa4c)
