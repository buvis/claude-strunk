---
prd: docs/dev/project-management/prds/wip/00003-add-release-skill-lint-v1.md
review: 1
date: 2026-12-13
head_sha: bad3e1184b5236cf7d73aa5dce17c2c0877cf662
codex_thread_id: 01a26ea5-b55b-74b3-a859-c0d573deb4b8
reviewers: alice,blake,bob,carl
agents:
  alice: available
  blake: available
  bob: available
  carl: available
dispatch_rows:
  bob: c43e271e
  carl: 1016ec78
---

# Review: 00003-add-release-skill-lint-v1

Diff range: `e6dd4403f051b08dcdbaf83be9504c4988135ff6..bad3e1184b5236cf7d73aa5dce17c2c0877cf662`

codex_rung_guard: not fired

## Review Summary

Reviewed: 8 completed tasks
PRDs checked: 00003-add-release-skill-lint-v1

### Agent Status

- Alice: ✅ Available (consensus lens, legacy engine)
- Blake: ✅ Available (blind lens, PRD-only)
- Bob: ✅ Available (codex, doubt lens D1-D5 + de-slop)
- Carl: ✅ Available (gemini via copilot backend, UI/design lens)
- Eve: ⏸️ Disabled (doubt reviewer resolved to codex; no codex-implemented task, guard not fired)

Pack: ok. Mechanical test-check blocks: none emitted (`[MECH]` lines absent — the repo ships no test files for the detectors to read).

### Notes on this cycle

- **Neither Alice nor Blake could execute `dev/bin/lint-skills`.** The warden hook refused the invocation in both subagents, so their verdicts rest on static reading plus `shellcheck` (clean). Carl (external CLI, outside the hook) did execute it, plus `dev/bin/release-checks`, the `jq` manifest steps and targeted bash repros, so the cycle does carry executed evidence.
- **Consolidation folded three distinct findings into row R2** (the merge warning named `dev/bin/lint-skills:84`, `:30`, `:133`, `:137` and the bare path): the bare-digit group-reset bug, the dead `|| true` error branches in `frontmatter_value`, and Alice's "no regression test ships with this diff". R2's rework scope therefore covers all three; the dead-branch item is restated verbatim in Alice's and Carl's sections below.

## Consolidated Findings

| Ref | Consensus | Severity | Issue | File | Task | Found By |
|-----|-----------|----------|-------|------|------|----------|
| R1 | [4/4] | 🟡 | A missing, mistyped or empty skills-root passes silently. With `lint-skills skils`, the glob does not expand, `[ -d ]` skips it, and the script prints `lint-skills: 0 skills, 0 violations` and exits 0. A CI or release misconfiguration would show green. Fail loud when `$skills_root` is not a directory or has zero skill dirs. | dev/bin/lint-skills:61 | 1 | ALICE, BLAKE, BOB, CARL |
| R2 | [3/4] | 🟠 | Starting a bare-digit run wipes the prefixed sibling groups. `group_prefix=() group_level=() group_text=() group_line=()` at lines 186-192 clears the shared arrays, including accumulated `Mode`/`Step` groups. For example, `## Mode 1`, then `### 1. Foo`, then `### Mode 2` loses the Mode 1 vs Mode 2 mismatch. The design groups prefixed headings by prefix token, and bare-digit runs must only reset their own group. Fix: keep bare-digit state in separate arrays, or delete only entries whose prefix is `__bare_digit_run__`. | dev/bin/lint-skills:186 | 1 | ALICE, BOB, CARL |
| R3 | [3/4] | 🟡 | Case-insensitive counting does not match the file the checks read. On Linux, a dir holding only `skill.md` counts as 1 and passes `count_skill_md`. Every check then reads the hard-coded `$skill_dir/SKILL.md`, which does not exist, and reports a misleading `missing frontmatter or name: key`, with a stderr redirect error from the heading loop. For `>1`, the design says to use the lexically-first match, but the code always uses `SKILL.md`. Resolve the actual matched path once in the main loop and pass it to the checks. | dev/bin/lint-skills:113 | 1 | ALICE, BLAKE, BOB |
| R4 | [2/4] | 🟡 | `check_references` applies backtick-form cleanup that the design does not specify. The `${path#*(}` strip and the `#fragment`/`?query` strip also run on backtick tokens (lines 231-234). A token such as a backticked `scripts/run.sh (x)` or `references/a#b` is mangled, so it can give a false positive or false negative. The design strips the fragment and query only for link targets. Branch on the match form. | dev/bin/lint-skills:228 | 1 | ALICE, BOB |
| R5 | [1/4] | 🟡 | `check_headings` runs about 63 lines (154-216), over the 50-line function limit. The numbered-sibling grouping (lines 179-212) could move into its own helper. | dev/bin/lint-skills:154 | 1 | ALICE |
| R6 | [1/4] | 🟡 | Rule (b) has no scope. Numbered-sibling groups are file-global and are never reset by a parent heading. Two legitimate sections, such as `## Phase 1` and a later `### Phase 1 detail`, or `Step 1` under different parents at different levels, would fail. The 11 current skills have no such pattern, so there is no false positive today. | dev/bin/lint-skills:125 | 1 | BLAKE |
| R7 | [1/4] | 🟡 | Fence detection is narrow. It toggles only on column-0 triple backticks. It ignores tilde fences, indented fences (for example inside list items) and fences longer than three backticks. It also does not match the closing fence to the opener. A mismatch could hide real headings or count code-block `#` lines as headings. The spec only requires fence awareness, and `skills/python-patterns/SKILL.md:30-43` is handled correctly. | dev/bin/lint-skills:110 | 1 | BLAKE |
| R8 | [1/4] | 🟡 | Frontmatter parsing is single-line only. A YAML folded or block description (`description: >`) is read as ">" and reported as "does not start with Use when". CRLF files would also break the `^---$` match and the "Use when" check. All 11 current skills use single-line descriptions, so nothing fails today. | dev/bin/lint-skills:15 | 1 | BLAKE |
| R9 | [1/4] | 🟡 | The numbered-heading regex lacks the required word boundary. `## Mode 1` and `### Mode 2D` are treated as siblings. Require a word boundary after the number. | dev/bin/lint-skills:127 | 1 | BOB |
| R10 | [1/4] | 🟡 | Frontmatter extraction returns a value before it sees the closing `---`. A skill with one delimiter and matching keys can pass. Return values only after a complete block and propagate extraction failures to the existing diagnostics. | dev/bin/lint-skills:24 | 1 | BOB |
| R11 | [1/4] | 🟡 | The reference and slash-command checks scan frontmatter and discard every `grep` failure. Scan only the body and distinguish no matches from read or command errors. | dev/bin/lint-skills:170 | 1 | BOB |
| R12 | [1/4] | 🟡 | Two manifests with missing versions pass because both `jq -r` calls return `null`. Require a nonempty string at each version field before comparing them. | .github/workflows/lint.yml:19 | 6 | BOB |
| R13 | [1/4] | 🟡 | The fixture checks are described as one-off runs and no regression tests ship with the diff. Retain the fixtures and assertions in a runnable shell test that covers the lint rules, release exit status, and manifest comparison. | N/A | general | BOB |
| R14 | [1/4] | 🟡 | A push-triggered workflow reports failure after `master` changes. Verify that the effective rules for `master` require the `lint` check before merge and block direct pushes that bypass it. | .github/workflows/lint.yml:3 | 6 | BOB |
| R15 | [1/4] | 🟡 | check_headings exceeds 50 lines (65) and 4 nesting levels (5); separate bare-digit state tracking simplifies logic and brings function within limits | dev/bin/lint-skills:100 | 1 | CARL |
| R16 | [1/4] | 🟡 | No automated regression tests committed for lint-skills failure modes | N/A | general | CARL |
| R17 | [1/4] | ⚪ | The check functions return a flat 1 per check, not the violation count the design describes. `check_headings` can print many lines and still adds 1. This is harmless today because only zero versus non-zero is used, but it is inconsistent with the stated contract and would mislead a later "N violations" summary. | dev/bin/lint-skills:215 | 1 | ALICE |
| R18 | [1/4] | ⚪ | The shellcheck step covers only `dev/bin/lint-skills`. The spec's nice-to-have says `dev/bin/*`. Because the step is not scoped to all of `dev/bin/*`, it does not guard `release` or `release-checks`. | .github/workflows/lint.yml:26 | 2 | BLAKE |
| R19 | [1/4] | ⚪ | The workflow has no `permissions:` block, so it uses the default token scope. It also pins `actions/checkout@v4` by tag, not SHA. This is not required by the spec, but it is cheap hardening for a CI job that needs only read access. | .github/workflows/lint.yml:10 | 2 | BLAKE |
| R20 | [1/4] | ⚪ | The "prove it" tasks (v0.1.3 `apply-design-system`, fixture name mismatch, fixture version drift) leave no persisted test or fixture. By their wording they are one-off acceptance runs. Regression coverage for the intent checks therefore exists only in the PRD. | N/A | general | BLAKE |
| R21 | [1/4] | ⚪ | Could not execute `dev/bin/lint-skills`: the warden hook blocked every invocation, including `bash dev/bin/lint-skills`. Blake's verdicts rest on static reading plus manual inspection of the current skills' headings, descriptions and references. They are not an observed run. | dev/bin/lint-skills | general | BLAKE |
| R22 | [1/4] | ⚪ | The updated capsule still says work is in catchup with no tasks planned and describes the new workflow as future work. Update it to reflect the implemented lint and review state. | docs/dev/project-management/meta/project-capsule.md:24 | general | BOB |
| R23 | [1/4] | ⚪ | check_references uses prefix-strip parameter expansion that truncates backticked reference filenames containing parentheses | dev/bin/lint-skills:180 | 1 | CARL |

## Alice

Consensus lens, implementation-aware. Eight findings: the bare-digit group reset (🟡 in her wording, raised 🟠 by Bob and Carl), the fail-open skills root, `check_headings` over the 50-line limit, the dead error branches in frontmatter handling (`frontmatter_value` ends in `2>/dev/null || true`, so `if ! name=$(...)` at lines 92-95 and `if ! raw=$(...)` at 128-131 can never run, and the same `|| true` hides a missing or unreadable file), the absent regression test for the new executable logic, the case-insensitive count vs the hard-coded `SKILL.md` read, the backtick-form cleanup in `check_references`, and the flat per-check return value.

She did not execute `dev/bin/lint-skills` (warden hook) and did not work around the refusal. `shellcheck dev/bin/lint-skills` produced no output.

R1: fail
R2: pass
R3: pass
R4: pass
R6: pass
R7: fail
R8: pass
R9: fail
R10: fail
R11: pass
R12: fail
R13: pass

## Blake

Blind lens, PRD-only, found the code himself. Nine findings: fail-open skills root, rule (b) having no scope, narrow fence detection, single-line-only frontmatter parsing, the `skill.md` case mismatch, shellcheck not covering all of `dev/bin/*`, the missing `permissions:` block and tag-pinned `actions/checkout`, the "prove it" tasks leaving no persisted fixture, and his own inability to execute the script.

Spec items he verified by reading: all five required checks plus the success-summary line and the slash-command flag are implemented; `set -euo pipefail`, no `head`/`tail`, one line per violation, exit 1 on any violation; `dev/bin/release-checks:10` calls `lint-skills` after the SKILL.md loop and `set -e` propagates; `git ls-files -s` shows mode 100755; `.github/workflows/lint.yml` has the push-to-master and pull_request triggers, runs `lint-skills`, runs `jq empty` on both manifests and compares `.version` with `.plugins[0].version`, uses only `actions/checkout` and no secrets; both manifests read 0.2.0.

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

## Bob

Doubt lens (D1-D5) plus de-slop, codex, static sandbox. Ten FIX items, one VERIFY item, no KNOWN items.

FIX: the bare-numbered heading clearing the prefix groups (🟠); the missing word boundary in the numbered-heading regex; frontmatter extraction returning before the closing `---`; the file count including directories while the scan always opens uppercase `SKILL.md`; link cleanup also changing backticked paths; the reference and slash-command checks scanning frontmatter and discarding every `grep` failure; the success summary printed for an explicit missing skills root; two manifests with missing versions passing because both `jq -r` calls return `null`; the fixtures shipping as one-off runs with no regression test; and the project capsule still describing this work as future.

VERIFY: "Verify that the effective rules for `master` require the `lint` check before merge and block direct pushes that bypass it" (`.github/workflows/lint.yml:3`). **Not queued: command shape** — the item names a GitHub branch-protection state, not a runnable project verification command, so it stays an ordinary finding (R14) and is classified normally.

R1: fail
R2: pass
R3: pass
R4: fail
R6: pass
R7: fail
R8: pass
R9: fail
R10: fail
R11: pass
R12: fail
R13: pass

D1: pass
D2: pass
D3: pass
D4: pass
D5: pass

## Carl

Gemini via the copilot backend. The only lens that executed the code: he ran `dev/bin/lint-skills`, `dev/bin/lint-skills non_existent_dir`, `dev/bin/release-checks`, `shellcheck dev/bin/lint-skills` (no output), the two `jq` manifest steps from the workflow, and targeted bash repros of `frontmatter_value` with and without `|| true`, `strip_quotes`, the `check_headings` bare-digit reset, the `check_references` path stripping, and `${path#*(}` against a backticked path containing parentheses. No frontend surface in this diff, so he reviewed as a generalist.

Six findings: the group_prefix reset dropping prior prefix groups (🟠), `check_headings` at 65 lines and 5 nesting levels, `frontmatter_value` suppressing the awk exit status with `|| true` and leaving the callers' error branches as dead code, no `skills_root` existence check, no automated regression tests, and the prefix-strip expansion truncating backticked reference filenames containing parentheses.

R1: fail
R2: pass
R3: pass
R4: pass
R6: pass
R7: fail
R8: pass
R9: fail
R10: fail
R11: pass
R12: fail
R13: pass

Verdict: 23 findings
Tests: 0 passed, 0 failed, 0 skipped (suite run this cycle, dev/bin/release-checks exit 0, repo ships no test framework)
