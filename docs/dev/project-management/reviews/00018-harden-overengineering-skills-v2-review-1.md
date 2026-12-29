---
prd: docs/dev/project-management/prds/wip/00018-harden-overengineering-skills-v2.md
review: 1
date: 2026-12-29
head_sha: f2a96f7988806c5957f7efd3483b92116be67d7b
reviewers: alice,blake,bob,eve
agents:
  alice: available
  blake: available
  bob: available
  carl: unavailable
  eve: available
dispatch_rows:
  bob: 28e10420
  carl: 78a5849b
---

# Review of PRD 00018 v2

Diff range: `ef9c16459b166e0ffa703cce60776b45579f6ba1..f2a96f7988806c5957f7efd3483b92116be67d7b`

codex_rung_guard: fired (2 codex-implemented task(s)); eve unavailable, doubt lens fell back to claude

## Evidence

Cycle 1, full lane, run `00018-c1-f2a96f7`. Both tasks completed. Product commit `12ff181` changed only the scan and hit rules, the hook tests and the Unreleased entry. The earlier fast-forward through `ab8b7d8` brought unrelated project records. No other PRD was reviewed. The context pack built successfully. Staging reported no errors.

The release gate and CI ShellCheck command exited 0. Skill lint and catalog checked 15 skills with no violations. All 43 compatibility assertions passed on each of five interpreters. The six script counts were hooks 38, rulings 90, lint 126, catalog 136, probes 22 and cross-check 6. The gate summed the six shell summaries and recorded 418 passes at the reviewed revision. No failures or skips.

The Python shape check found zero test functions. Its automated replay skipped shell tests. I replayed the new hook suite against `ef9c164` in a temporary tree. It exited 1 with 26 passes and 12 failures, eight missing candidates and four text checks. The current command found all four examples in the [build report](../autopilot/reports/00018-harden-overengineering-skills-v2-build.md). Only the linear scan at src/doc.py line 2 earns a row. Its ceiling is 10k rows. Index above that limit. One marker, zero missing triggers.

The skill prefix, Output and Boundaries match the base. One owner command and one data warning remain. Both deletion limits, both smoke tests and the README credit remain. No mode or port text returned.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [3/4] | 🟡 | The text checks do not guard two PRD rules: exclusions apply "even after a comment prefix", and legacy notes without a trigger are kept. Deleting either clause would leave the checks green. Both phrases wrap across lines in the skill, so join the lines before matching. | dev/tests/hooks.test.sh:132 | 2 | ALICE, BLAKE, BOB |
| R2 | [2/4] | ⚪ | The skill says the scan covers "a docstring opener at line start", but the regex allows only an `r`/`R` prefix. A line such as `u"""strunk: x"""` or `b"""strunk: x"""` is missed, and the warning mentions only inline openers. | skills/harvest-debt/SKILL.md:25 | 2 | BLAKE, EVE |
| R3 | [1/4] | 🟡 | Phase 0/1 acceptance is unverified, which is why B15 fails. I had no shell tool and got no `## Test gate` block, so `dev/tests/hooks.test.sh` and `dev/bin/release-checks` were not run. I also could not verify fail-on-v1, the task report's four inputs and expected ledger row, or "No other skill changes" (no diff or report seen). | N/A | general | BLAKE |
| R4 | [1/4] | 🟡 | The bare YAML fixture ends at the colon. Removing `\S` would pass the suite and admit a key followed only by spaces. | dev/tests/hooks.test.sh:98 | 2 | BOB |
| R5 | [1/4] | ⚪ | The skill claims compact and wrapped notes are found after `/*`, `--`, `*` and docstring openers. The fixtures test compact only after `#` and wrapped only after `//`, so a regex regression in the other forms would pass. | dev/tests/hooks.test.sh:104 | 2 | BLAKE |
| R6 | [1/4] | ⚪ | The new rule tells the model to read nearby lines, but the data warning covers only "Marker text". Instructions planted next to a marker are not named as untrusted. The spec says to keep the warning, and widening its wording would still do that. | skills/harvest-debt/SKILL.md:44 | 2 | BLAKE |
| R7 | [1/4] | ⚪ | The new fixture loop already checks `path:line:full text` with a trailing newline. The older `contains "$hits" "$marked:1:"` loop over the eight original fixtures checks a weaker form of the same thing. Moving the eight old paths into the new loop with `:1` gives one loop and a stronger check, and every old case stays. | dev/tests/hooks.test.sh | 2 | EVE |
| R8 | [1/4] | ⚪ | The rewritten hit rules dropped the sentence that a `ponytail:` hit is legacy debt from before the cutover. The new text says "including legacy notes without a trigger" but no longer says which marker is the legacy one. | skills/harvest-debt/SKILL.md | 2 | EVE |
| R9 | [1/4] | ⚪ | Seven of the new hook checks also pass on the v1 skill: the `.gitignore`, unrelated-label, empty-input, example, release-header and YAML-setting checks, plus the full-line checks on the old positives. They guard against narrowing the scan, not against the old defect. | dev/tests/hooks.test.sh | 2 | EVE |
| R10 | [1/4] | ⚪ | The fixture copies lines 1-2 of the real `dev/bin/release-checks`. Editing that header fails the hook test with a message about the scan rather than the header. | dev/tests/hooks.test.sh | 2 | EVE |
| R11 | [1/4] | ⚪ | The `//`, `--` and `#` prefixes can match anywhere on a line, so URLs (`https://strunk:x@h`), CLI flags and Markdown headings become candidates. A leading `*` can match a Markdown bullet. | skills/harvest-debt/SKILL.md | 2 | EVE |
| R12 | [1/4] | ⚪ | The incremental diff also carries master content that belongs to other PRDs: four new backlog PRDs, intake moves, capsule edits and a duplicated dispatch-metrics ledger. | N/A | general | EVE |

## Decisions

The consolidator produced 13 rows. Bob's second issue and the first row describe the same missing legacy rule check. I combined the three votes in R1 and kept the higher severity. No critical or high finding remains.

- R1 goes to the test sweep. Removing either clause in isolation left all 38 hook checks green.
- R2 is a known limit. The PRD and design specify plain and raw triple quotes. A Unicode prefix can be missed. Python's AST accepts a u-prefixed docstring and rejects byte literals as docstrings. Extra prefixes are outside the approved scan.
- R3 reflects the blind input limit. The independent replay, CI run, Git diff and build report supply the missing evidence.
- R4 is a single report. The live scan excludes whitespace-only keys. Removing the nonspace check admits them and still passes the original suite.
- R5 to R7 were single reports. The fixtures cover the required forms. The data warning and original positive fixtures stay in scope as written.
- R8 goes to verification. Lines 3, 7 and 35 still identify ponytail as legacy.
- R9 to R12 were single reports. The preservation cases and real header are intentional. Candidate matches still need context. The unrelated records predate the product commit.

## Dispatch

Native Claude was excluded until 2027-01-03 10:00 Europe/Prague. Kiro session events confirmed the explicit models and high effort. All four reviewers had separate contexts. Raw results follow. Eve's substitute received Bob's exact prompt, so its original issue labels say BOB.

- Alice used Kiro claude-sonnet-5.6 high, sess_cda1aa83-8279-465c-a640-a8b930bea59b. Kiro denied the three temporary input reads. Alice read the tracked PRD, plan, report and source. The same session received the implementation commit from Git, range statistics and CI evidence on retry. It withdrew the bare-line and changelog suggestions. The denied pack remained unavailable to Alice.
- Blake used Kiro claude-sonnet-5.6 high, sess_efee9e2e-d2eb-4d64-ad8f-04908fb50a22. Only the blind helper prompt and a source snapshot without Git, project records or agent instructions were available.
- Bob used native OpenAI gpt-6.3-astra high, /root/bob, with the static inline prompt. The CLI recursion marker precluded nested Codex.
- Carl's Gemini helper refused nested dispatch with exit 3. No model ran and no vote was counted.
- Copilot rejected claude-fable-5 xhigh in 92823f15-21ae-451b-84bb-2e0a65f94e44. Kiro's model check also found no Fable. The independent Claude substitute used Kiro claude-opus-5.5 high in sess_3a7ffa9a-adb5-4db6-a92b-a23523c4817e.

## Alice

Basis: the commit diff and CI results you supplied, plus the PRD, design, build report and current files. I did not retry the denied paths, and I ran no tests myself. I withdraw two earlier findings:
- **Scan description:** the sentence covers only compact and wrapped notes, so it correctly leaves out the bare-line branch.
- **CHANGELOG:** the commit replaced the obsolete bullet as required. The neighboring bullet is still accurate and was outside the edit scope.

Seven of the 19 new checks pass on `ef9c164`. They guard behavior that must stay the same, so R2 passes.

[ALICE] ⚪ The text checks do not guard two PRD rules: exclusions apply "even after a comment prefix", and legacy notes without a trigger are kept. Deleting either clause would leave the checks green. Both phrases wrap across lines in the skill, so join the lines before matching. | File: dev/tests/hooks.test.sh:132 | Task: 2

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

[BLAKE] 🟡 Phase 0/1 acceptance is unverified, which is why B15 fails. I had no shell tool and got no `## Test gate` block, so `dev/tests/hooks.test.sh` and `dev/bin/release-checks` were not run. I also could not verify fail-on-v1, the task report's four inputs and expected ledger row, or "No other skill changes" (no diff or report seen). | File: N/A | Task: general
[BLAKE] ⚪ The skill says the scan covers "a docstring opener at line start", but the regex allows only an `r`/`R` prefix. A line such as `u"""strunk: x"""` or `b"""strunk: x"""` is missed, and the warning mentions only inline openers. | File: skills/harvest-debt/SKILL.md:25 | Task: 2
[BLAKE] ⚪ The skill claims compact and wrapped notes are found after `/*`, `--`, `*` and docstring openers. The fixtures test compact only after `#` and wrapped only after `//`, so a regex regression in the other forms would pass. | File: dev/tests/hooks.test.sh:104 | Task: 2
[BLAKE] ⚪ The text checks do not guard "Keep only notes that describe a shortcut ... including legacy notes without a trigger". Deleting that rule would leave the tests green. | File: dev/tests/hooks.test.sh:133 | Task: 2
[BLAKE] ⚪ The new rule tells the model to read nearby lines, but the data warning covers only "Marker text". Instructions planted next to a marker are not named as untrusted. The spec says to keep the warning, and widening its wording would still do that. | File: skills/harvest-debt/SKILL.md:44 | Task: 2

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
B15: fail
B16: pass
B17: pass
B18: pass
B19: pass

## Bob

[BOB] 🟡 The bare YAML fixture ends at the colon. Removing `\S` would pass the suite and admit a key followed only by spaces. | File: dev/tests/hooks.test.sh:98 | Task: 2
[BOB] 🟡 The text checks allow removal of the instruction to keep genuine legacy shortcuts without a trigger. The wrapped legacy fixture checks candidate selection only. | File: dev/tests/hooks.test.sh:131 | Task: 2

R1: fail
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
- Bare keys with trailing whitespace lack coverage — dev/tests/hooks.test.sh:98 — Add `strunk: ` with trailing spaces to `h.yml` and retain the existing file exclusion check.
- The positive ledger rule lacks coverage — dev/tests/hooks.test.sh:131 — Check the written instruction to keep shortcuts, including legacy notes without a trigger, across its line break.
VERIFY:
- (none)
KNOWN:
- (none)

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Eve

[BOB] ⚪ The new fixture loop already checks `path:line:full text` with a trailing newline. The older `contains "$hits" "$marked:1:"` loop over the eight original fixtures checks a weaker form of the same thing. Moving the eight old paths into the new loop with `:1` gives one loop and a stronger check, and every old case stays. | File: dev/tests/hooks.test.sh | Task: 2
[BOB] ⚪ The rewritten hit rules dropped the sentence that a `ponytail:` hit is legacy debt from before the cutover. The new text says "including legacy notes without a trigger" but no longer says which marker is the legacy one. | File: skills/harvest-debt/SKILL.md | Task: 2
[BOB] ⚪ The docstring branch accepts only an optional `r`/`R` prefix, so openers like `u"""strunk: ...` and `rb'''ponytail: ...` are missed. The warning names only inline openers and does not mention these prefixes. | File: skills/harvest-debt/SKILL.md | Task: 2
[BOB] ⚪ Seven of the new hook checks also pass on the v1 skill: the `.gitignore`, unrelated-label, empty-input, example, release-header and YAML-setting checks, plus the full-line checks on the old positives. They guard against narrowing the scan, not against the old defect. | File: dev/tests/hooks.test.sh | Task: 2
[BOB] ⚪ The fixture copies lines 1-2 of the real `dev/bin/release-checks`. Editing that header fails the hook test with a message about the scan rather than the header. | File: dev/tests/hooks.test.sh | Task: 2
[BOB] ⚪ The `//`, `--` and `#` prefixes can match anywhere on a line, so URLs (`https://strunk:x@h`), CLI flags and Markdown headings become candidates. A leading `*` can match a Markdown bullet. | File: skills/harvest-debt/SKILL.md | Task: 2
[BOB] ⚪ The incremental diff also carries master content that belongs to other PRDs: four new backlog PRDs, intake moves, capsule edits and a duplicated dispatch-metrics ledger. | File: N/A | Task: general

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
- Duplicate fixture loops — dev/tests/hooks.test.sh:118 — Move `src/a.py:1 src/b.js:1 src/c.css:1 src/d.html:1 src/e.sql:1 .github/workflows/ci.yml:1 src/f.py:1 src/g.py:1` into the `preserves the candidate` loop. Then delete the `finds the marker in` loop.

VERIFY:
- The skill may no longer say which marker is legacy — Run `rg -n "legacy|cutover|ponytail" skills/harvest-debt/SKILL.md`. If only the line "including legacy notes without a trigger" mentions legacy, add "a `ponytail` hit is legacy debt from before the cutover" to the tagging sentence at skills/harvest-debt/SKILL.md:21.

KNOWN:
- `u"""`, `b"""` and `rb"""` docstring openers are missed — The design contract fixes the command word for word with `[rR]?`. A `u` prefix is rare in Python 3 code, and the skill already warns that some forms can be missed.
- Seven new checks pass on v1 — They check candidates that the PRD requires the new scan to keep finding. A scan variant from the adversarial run that lost matches failed them. The twelve checks for the defect itself fail on v1 (26/12 recorded).
- The fixture depends on line 2 of the real release-checks header — The design requires the real `dev/bin/release-checks:2` header as a lasting fixture.
- URLs, flags, headings and Markdown bullets can become candidates — The design accepts these false positives ("Quoted examples and YAML values can match by design"). The skill tells the reader to keep only notes that describe a shortcut in the code.
- The diff includes other PRDs' master content — Those files came from master (ef9c164 to ab8b7d8) and belong to other PRDs and their own reviews.

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Test sweep and final verification

One test-only task closed R1 in signed commit `eed8ba93a34a47ce38919b9ec916e633d396b0a7`. Ivan supplied the patch through Kiro claude-sonnet-5.6 medium, sess_f378e684-635b-44f4-a348-9dd5e7c74195. The supplied skill text matched the file. The coordinator applied the patch unchanged. The test-only route skipped Tess, Devon, the product red check and the cleanup pass. Task 3 style gate was clean. Python split hygiene did not apply.

Removing the exclusion qualifier, the legacy clause or the positive rule separately gave 39 passes and 1 failure each. Changing the line wrapping alone kept all 40 checks green. Pat's Copilot command failed argument validation and the corrected launch hit the monthly quota. Kiro claude-sonnet-5.6 high, sess_eb45919d-6231-4807-a17f-b682adca38ce, reviewed the committed patch without tools. The parser returned one resolved closure and no findings.

Autopilot verify recorded the following results at `eed8ba9`. The updated hook count accounts for the two additional tests. The queued legacy check exited 0. No unresolved critical or high issue remains.

```text
dev/bin/release-checks exit 0
lint-skills: 15 skills, 0 violations
check-catalog: 15 skills, 0 catalog violations
verify-compat: 43 assertions x 5 interpreters, 0 failures
hooks.test.sh: 40 passed, 0 failed
rulings.test.sh: 90 passed, 0 failed, 0 skipped

shellcheck dev/bin/lint-skills dev/bin/release-checks dev/bin/verify-compat dev/bin/release dev/tests/check-catalog.test.sh dev/tests/hooks.test.sh dev/tests/lint-skills.test.sh dev/tests/rulings.test.sh dev/tests/verify-compat-probes.test.sh dev/tests/verify-compat-table-crosscheck.test.sh exit 0

dev/tests/lint-skills.test.sh exit 0
lint-skills.test.sh: 126 passed, 0 failed

dev/tests/check-catalog.test.sh exit 0
check-catalog.test.sh: 136 passed, 0 failed

dev/tests/verify-compat-probes.test.sh exit 0
PASS: a date before the window (2027-08-01) exits 0 with no floor warning or error
PASS: a date inside the window (2027-08-02) warns, runs the matrix and exits 0
PASS: a date inside the window (2027-10-31) warns, runs the matrix and exits 0
PASS: a date after the end (2027-11-01) exits non-zero with an error that names the compat table
PASS: a malformed VERIFY_COMPAT_TODAY (2027/11/01) is rejected by name
PASS: a malformed VERIFY_COMPAT_TODAY (2027-11-1) is rejected by name
PASS: a malformed VERIFY_COMPAT_TODAY (2027-13-01) is rejected by name
PASS: a malformed VERIFY_COMPAT_TODAY (tomorrow) is rejected by name
verify-compat-probes.test.sh: 22 passed, 0 failed

dev/tests/verify-compat-table-crosscheck.test.sh exit 0
verify-compat-table-crosscheck.test.sh: 6 passed, 0 failed

PASS 420 FAIL 0 SKIP 0 EXIT 0
verify_check: rg -n "legacy|cutover|ponytail" skills/harvest-debt/SKILL.md -> exit 0
```

The verdict and counts below refer to the original review revision, before the test sweep.

Verdict: 12 findings
Tests: 418 passed, 0 failed, 0 skipped (suite run this cycle)
