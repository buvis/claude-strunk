---
prd: docs/dev/project-management/prds/wip/00003-add-release-skill-lint-v1.md
review: 2
date: 2026-12-13
head_sha: 5edaa6a80f2239948037894eff965964c7a3c2f5
codex_thread_id: 01a26ea5-b55b-74b3-a859-c0d573deb4b8
reviewers: alice,blake,bob,carl
agents:
  alice: available
  blake: available
  bob: available
  carl: available
dispatch_rows:
  bob: 62fe36f9
  carl: c6b682bc
---

# Review: 00003-add-release-skill-lint-v1 (cycle 2)

Diff range: `bad3e1184b5236cf7d73aa5dce17c2c0877cf662..5edaa6a80f2239948037894eff965964c7a3c2f5`

codex_rung_guard: not fired

## Review Summary

Reviewed: 10 completed tasks (incremental review of the cycle-1 rework)
PRDs checked: 00003-add-release-skill-lint-v1

### Agent Status

- Alice: ✅ Available (consensus lens, legacy engine)
- Blake: ✅ Available (blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop; resumed thread `01a26ea5`)
- Carl: ✅ Available (gemini via copilot backend, UI/design lens) — reported no issues
- Eve: ⏸️ Disabled (doubt reviewer resolved to codex; no codex-implemented task, guard not fired)

Pack: ok. Mechanical test-check blocks: none emitted (`[MECH]` lines absent).

### Notes on this cycle

- **Cycle-1 findings R1-R5 and the dead `|| true` branches are resolved.** Alice verified each against the reworked script; the new regression suite `dev/tests/lint-skills.test.sh` reports 13 passed, 0 failed.
- **The rework introduced new findings of its own.** Three of them concern the new test suite's own strength (tautological or self-referential fixtures), two concern a `find | sort | head -n 1` pipeline the PRD explicitly forbids, and one is a new CI/release divergence on case-only `skill.md`.
- **Two Blake findings were auto-dismissed by the settled-decisions ledger** (both single-voice, settled in cycle 1): the `jq -r` null-equals-null manifest comparison, and single-line frontmatter parsing. They are listed below.
- Carl executed the suite, `dev/bin/lint-skills`, `dev/bin/release-checks` and targeted bash repros; he found the `find | sort | head -n 1` pipeline does NOT fail under `pipefail` in 50 repeated runs, which bears on R1's SIGPIPE claim (the convention violation stands; the crash risk is unproven).

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [2/4] | 🟡 | `resolve_skill_md` pipes into `head -n 1` (`find | sort | head -n 1`). The PRD Must-have, the design doc and the script's own convention all say "no piping to head/tail". Under `set -o pipefail` an early `head` exit can also give SIGPIPE status 141, which aborts the run through `set -e` at the call site. Replace it with a bash-native first-element pick, for example `mapfile -t c < <(find ... | sort)` and then `${c[0]}`. | dev/bin/lint-skills:71 | 9 | ALICE, BLAKE |
| R2 | [2/4] | 🟡 | The release-checks tests do not cover the lint-skills wiring. The missing-SKILL.md case is caught by the old loop at dev/bin/release-checks:6-8, and the "ok" skill passes with or without the `dev/bin/lint-skills` call at dev/bin/release-checks:10. Deleting that line would leave the suite green. PRD task 4's acceptance is "a deliberately broken skill makes release-checks exit non-zero". Add a scratch skill that has a SKILL.md but a mismatched `name:`, and assert exit 1 with the lint violation line. | dev/tests/lint-skills.test.sh:125 | 10 | ALICE, BOB |
| R3 | [2/4] | 🟡 | The manifest-version test re-implements the workflow's jq comparison in a local `check_manifest_versions`. It does not execute the `.github/workflows/lint.yml` step. Editing or breaking the workflow step cannot fail the test, so the matching and drift cases check only the test's own copy. The repo-manifests-agree case is the only part that has value. Either extract the comparison into a shared script that both the workflow and the test call, or drop the synthetic cases. | dev/tests/lint-skills.test.sh:137 | 10 | ALICE, BOB |
| R4 | [1/4] | 🟠 | CI now accepts a valid lowercase-only `skill.md`, but the release preflight still requires `SKILL.md`. On Linux, a case-only rename can pass CI and fail release. Run the existing release preflight in CI to enforce the same filename requirement. | .github/workflows/lint.yml:12 | 9 | BOB |
| R5 | [1/4] | 🟡 | Extra deliverable the spec doesn't ask for: a 187-line regression suite `dev/tests/lint-skills.test.sh`. `.github/workflows/lint.yml` also gets a step that runs it. The suite passes (13 passed, 0 failed) but is scope beyond the PRD. | .github/workflows/lint.yml:27 | general | BLAKE |
| R6 | [1/4] | 🟡 | File discovery still counts matching directories. A skill with a valid `SKILL.md` and a directory named `skill.md` fails as a duplicate. Collect regular-file matches once and use that list for both the count and the selected path. This also removes the new `sort | head` pipeline, which violates the script contract and can fail under `pipefail`. | dev/bin/lint-skills:64 | 9 | BOB |
| R7 | [1/4] | 🟡 | The rework adds an SC2094 suppression despite the repository rule against suppression markers. Remove it and resolve the warning at its source if ShellCheck emits it. | dev/bin/lint-skills:144 | 9 | BOB |
| R8 | [1/4] | 🟡 | The selected path is the only argument used by the description, heading, and slash-command checks. Remove their unused directory arguments and use the path directly. | dev/bin/lint-skills:84 | 9 | BOB |
| R9 | [1/4] | ⚪ | The lexically-first pick for more than one SKILL.md in `resolve_skill_md` has no test, and `sort` order depends on locale (`SKILL.md` versus `skill.md`). Add a test with two case-variant files, and run the sort with `LC_ALL=C`. | dev/bin/lint-skills:69 | 9 | ALICE |
| R10 | [1/4] | ⚪ | The comment on `record_sibling` talks about a "nameref-free convention". The function silently reads and writes the caller's `local -a group_*` arrays through bash dynamic scoping, so it only works when called from `check_headings`. The comment could say that plainly. | dev/bin/lint-skills:124 | 9 | ALICE |
| R11 | [1/4] | ⚪ | The fence detector only recognises lines starting with three backticks. `~~~` fences and indented fences are not tracked, so a `#` comment inside one would be counted as a heading. An unclosed fence silently hides all later headings. | dev/bin/lint-skills:155 | 1 | BLAKE |
| R12 | [1/4] | ⚪ | The reference check only matches backtick spans that begin with `references/`, `scripts/` or `assets/`. A span like `` `cat scripts/x.sh` `` is missed. A glob like `` `scripts/*.sh` `` would be reported as a dead link. | dev/bin/lint-skills:202 | 1 | BLAKE |

### Auto-dismissed (ledger)

- [BLAKE] ⚪ The manifest version check passes when both `.version` and `.plugins[0].version` are missing, because `jq -r` prints "null" for each and they compare equal. | File: .github/workflows/lint.yml:19 — single-voice (review-close refused it as a task: single_voice_fix)
- [BLAKE] ⚪ Frontmatter parsing is single-line only. A folded or multi-line `description: >-` is read as ">-" and fails the "Use when" check. It fails closed, but the message is misleading. | File: dev/bin/lint-skills:20 — single-voice

## Alice

Cycle 2 incremental review. Ran `dev/tests/lint-skills.test.sh`: 13 passed, 0 failed. Read the reworked `dev/bin/lint-skills` and `dev/bin/release-checks`. Did not run the old script, so the fail-first claims come from reading the pre-rework code at `bad3e11`.

Prior findings:

- R1 (fail-open skills root): resolved. `dev/bin/lint-skills:10` and `:267` now exit 1.
- R2 (bare-digit reset wiping prefixed groups): resolved. Bare-digit state is now separate, in the `bare_*` variables at `dev/bin/lint-skills:151`.
- R3 (hard-coded SKILL.md path): resolved. The resolved path is passed to every check.
- R4 (backtick path mangling): resolved. `dev/bin/lint-skills:207` branches on the match form.
- R5 (check_headings length): resolved. The function spans lines 145-194, exactly 50 lines, nesting at most 4.
- Dead `|| true` error branches: resolved, removed at `dev/bin/lint-skills:35`.
- R13 (regression tests): only partly resolved — see R2, R3, R9 above.

New findings: R1, R2, R3, R9, R10 above, plus one ⚪ naming point — the test named "a real skipped heading level is still caught" uses `## Mode 1`, `### 1.`, `#### Mode 2`, which has no skipped level (2 to 3 to 4); it fails against the old code through a sibling-level mismatch, which is correct coverage, but the name says the wrong thing (`dev/tests/lint-skills.test.sh:78`).

Rubric verdicts:

R1: fail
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

## Blake

Findings: R1, R5, R11, R12 above, plus the two ledger-dismissed items.

Verified:

- `bash dev/bin/lint-skills` reports "lint-skills: 11 skills, 0 violations" on the current `skills/`. The bare invocation `dev/bin/lint-skills` was blocked by the Bash hook; `bash dev/bin/lint-skills` was used.
- `git show v0.1.3:skills/apply-design-system/SKILL.md` extracted to a temp skills root: the script exits 1 and reports "Mode 2" at level 3 against sibling "Mode 1" at level 2 (line 23), the same for "Mode 3" (line 42), and the `/apply-design-system` slash-command invocation.
- No false positive on `skills/python-patterns/SKILL.md` (fence-aware scan).
- `git ls-files -s` shows mode 100755 for `dev/bin/lint-skills`.
- `dev/bin/release-checks:10` calls `dev/bin/lint-skills` after the SKILL.md loop, under `set -euo pipefail`.
- `.github/workflows/lint.yml` has push on master, pull_request, `dev/bin/lint-skills`, `jq empty` on both manifests, and the `.plugins[0].version` comparison. Only `actions/checkout@v4`, no secrets, plus a shellcheck step.
- Did not run the CI version-mismatch fixture. The suite's `check_manifest_versions` helper copies the workflow's logic (`dev/tests/lint-skills.test.sh:153`) and detects drift.

B1: fail
B2: pass
B3: pass
B4: pass
B5: pass
B6: fail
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

FIX: R4, R6, R2, R3, R7, R8 above, plus two test-strength items folded into R2 by consolidation — the heading regression at `dev/tests/lint-skills.test.sh:94` claims to test a level skip but its levels are 2, 3 and 4 (it fails on the sibling mismatch), and the literal-path test at `:107` ignores command failure and passes whenever `does not resolve` is absent, even if the linter never runs.

VERIFY: (none)

KNOWN: (none)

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

[CARL] ✅ No issues found

Backend: gemini via copilot. Executed `dev/tests/lint-skills.test.sh`, `dev/bin/lint-skills`, `dev/bin/release-checks`, `shellcheck` on both shell files, and targeted bash repros of the `${arr[@]:-}` expansion, the `record_sibling` dynamic scoping, and `find | sort | head -n 1` under `pipefail` (50 iterations, no failure). `shellcheck` reports one SC2016 info on `dev/tests/lint-skills.test.sh:106` (single-quoted backtick span in a fixture), which is a false positive for that fixture.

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

Verdict: 12 findings
Tests: 13 passed, 0 failed, 0 skipped (suite run this cycle, dev/tests/lint-skills.test.sh exit 0; dev/bin/release-checks exit 0 at staging)
