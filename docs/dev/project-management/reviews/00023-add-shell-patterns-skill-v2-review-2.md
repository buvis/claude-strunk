---
prd: docs/dev/project-management/prds/wip/00023-add-shell-patterns-skill-v2.md
review: 2
date: 2026-12-29
head_sha: f3c2a1e6b90485871540ea8006d2ceddebad67bf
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

# Review of PRD 00023 v2, cycle 2

Diff range: `a7a7e4faa3734b4d1e7037f0b6f564fc673c8989..f3c2a1e6b90485871540ea8006d2ceddebad67bf`

codex_rung_guard: fired (6 codex-implemented task(s)); eve unavailable, doubt lens fell back to claude

## Review Summary

The three cycle 1 fixes hold. Task 5 checks cleanup placement and requires the endless reader to exit successfully. Task 6 reads the computed status before marking completion. The corrected skill, tests and changelog shipped together in `abc5d5f`. The next commit changed only the two dispatch logs and cycle 1 review notes.

### Agent Status

Stage `00023v2-c2` returned all five prompts, a context pack and no errors. The review covered the rework since cycle 1. The source copy for the blind review covered the entire product. Each dispatch passed the agent availability check.

- Alice used Kiro Claude Sonnet 5.6 high in `sess_fc58a2a6-e028-4ff1-8820-f38ab1e41dd7` with the full review context, plan, test evidence and diff.
- Blake used Kiro Claude Sonnet 5.6 high. Discarded `sess_428f7d9f-0440-411f-9c30-1b2265a57834` because it read a v1 review cited by the PRD. The single retry, `sess_264a81b9-8ec3-4993-800f-d2f254426110`, used a detached source copy. Both prompts matched the stdout of `prepare.py resume --blind`. The retry had no Git history, plans, review records or test results.
- Bob used native OpenAI `gpt-6.3-astra` high in `01a2c3c3-a91e-72f1-b700-dbff6110e935`. The host session and turn metadata confirm the provider, model and effort. Dispatch `b0f5cd0c` closed successfully. The complete static prompt was 95,748 bytes.
- Carl was unavailable. The nested Gemini guard refused the route in cycle 1 with exit 3. Copilot reported exhausted monthly quota. The operator prohibited retries. Dispatch `1b51ad73` closed without inference. Neither blocked CLI was launched.
- Kiro lists no Fable 5. The other routes remain exhausted. Eve's substitute used Kiro Claude Opus 5.5 high in `sess_edad7db9-5bff-483e-b978-6caf9e42a5bd`. The substitute received Bob's exact static prompt. Its raw prefix is BOB. Its independent findings count as EVE.
- Kiro selected the stated model and high effort before each response. The two doubt reviewers each returned all 12 consensus verdicts, all five doubt verdicts and all three buckets. Alice returned all 12 consensus verdicts. Blake returned all 19 blind verdicts. The raw prompt and stream files use `00023v2-c2` under `docs/dev/tmp/`.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [1/4] | 🟡 | The blind reviewer could not verify the suite, ShellCheck, both status matrices or the fail-first run. | dev/tests/rulings.test.sh | general | BLAKE |
| R2 | [1/4] | 🟡 | The blind copy omitted the build, inversion and inventory records. | N/A | general | BLAKE |
| R3 | [1/4] | 🟡 | Line 16 could lose the cleanup command without failing its text check. | dev/tests/rulings.test.sh:186 | 2 | BLAKE |
| R4 | [1/4] | ⚪ | The stdout check cannot detect inherited cleanup. | dev/tests/rulings.test.sh:273 | 2 | BLAKE |
| R5 | [1/4] | ⚪ | The extraction fallback might call an undefined fail_test function. | dev/tests/rulings.test.sh:255 | 5 | EVE |

## Verification and decisions

The consolidator returned five findings and no automatic dismissals. No prior check was pending. No mechanical finding appeared. The Python replay skipped this Bash diff because it found no test functions. The build and cycle 1 rework records contain the Bash mutation results.

- R1 discard. Blake marked B1 and B15 fail for lack of access. The build record and cycle 1 rework notes contain the fail-first results. The gate reused 201 passing tests. ShellCheck exited 0 in cycle 2. All nine fixed status cases passed on each shell with inherited variables and print-only probes.
- R2 discard. The detached copy excluded project records by design. Git lists the v2 build record, v1 review 1, triage 00031 and the December 24 inventory at the reviewed commit. The historical records are unchanged. The v2 build record includes the new read and trap inversions.
- R3 discard. Confirmed. Line 397 checks the creation fragment. Line 16 still contains the command and its probe uses the same command after creation. The PRD changes line 24 only. The single-voice rule excludes this medium finding from the sweep.
- R4 discard. Cycle 1 R4 already tested this claim. Replacing the normal case with a print of the inherited path produced nonempty output on both shells. That fails the empty-output assertion. The sentinel survived.
- R5 discard. The suggested search returned one definition at dev/tests/rulings.test.sh:17. It increments the failure count and prints the failure. VERIFY not queued: command shape. The search is a source inspection.

The guard passed at cycle 2 of 2. No critical or high finding remains. Each finding came from one reviewer. The decision gate created no tasks. No task qualifies for the tail sweep.

Autopilot 0.10.0 saved ten verdicts without their source labels. I restored the labels from the two raw reviews with `statectl`. The report label `fable` identifies Eve's slot. Claude Opus 5.5 served that review.

## Alice

[ALICE] ✅ No issues found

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

[BLAKE] 🟡 Not executed: I had no shell and the inputs had no Test gate block, so `dev/bin/release-checks`, `shellcheck` and the status matrix on both shells are unverified, as is the fail-first run on the old advice. B1 and B15 fail for this reason, not because of an observed test failure | File: dev/tests/rulings.test.sh | Task: general
[BLAKE] 🟡 `docs/dev/` is absent from this checkout, so I could not check the Phase 0 record, the retained inversion evidence (review-1, triage 00031) or the 2026-12-24 script inventory. It may have been left out of the blind copy, so confirm these files exist at HEAD | File: N/A | Task: general
[BLAKE] 🟡 No test binds the line 16 deletion command (skills/shell-patterns/SKILL.md:16) to the skill text. The text guard at dev/tests/rulings.test.sh:397 matches only `tmp_dir=$(mktemp -d)`, and `make-tmp.sh` is a hand copy. Removing the `trap 'rm -rf -- "$tmp_dir"' EXIT` text from line 16 would leave line 24's "Use the deletion command from the `mktemp -d` rule" pointing at nothing, and I found no check that would fail | File: dev/tests/rulings.test.sh:186 | Task: Phase 1
[BLAKE] ⚪ The "leaves inherited storage alone" assertion cannot detect a cleanup defect: `finished.sh` never reads `tmp_dir` and has no cleanup, so `trap-output` stays empty whatever is inherited. The `owned.sh` cases are the only real check of the cleanup boundary | File: dev/tests/rulings.test.sh:273 | Task: Phase 1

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

[BOB] ✅ No issues found

FIX:
- (none)

VERIFY:
- (none)

KNOWN:
- (none)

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
D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Eve

[BOB] ⚪ The new extraction `status_trap=$(rg '^trap ' finished.sh) || fail_test "finished.sh gives a status-only trap"` calls `fail_test`. The reuse inventory names only `check`, `contains` and `skip_test`, so nothing shows that `fail_test` exists. The fallback runs only when `rg` finds no match, and the 201-pass gate never reached it. If the function is missing, the branch ends with exit 127 instead of a FAIL line. The failure stays loud because a missing summary fails the run, but the message misleads. | File: dev/tests/rulings.test.sh:255 | Task: 5

FIX:
- (none)

VERIFY:
- Check whether the `fail_test` fallback has a definition. Run `rg -n 'fail_test *\(\)' dev/tests/rulings.test.sh` and expect one function definition. If there is none, replace the call with `check "finished.sh gives a status-only trap" false`.

KNOWN:
- (none)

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

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

Verdict: 5 findings
Tests: 201 passed, 0 failed, 0 skipped (reused from last-verification.json at abc5d5f)
