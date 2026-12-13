# Decision Audit Log: 00003-add-release-skill-lint-v1

PRD: `00003-add-release-skill-lint-v1.md`
Started: 2026-12-13T09:34:21Z
Completed: 2026-12-13T09:34:21Z
Autonomous: 11  |  Deferred: 4  |  Doubts: 0

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: design approach for dev/bin/lint-skills (PRD 00003)

**Choice**: chose bash+jq per-check-function script over single-awk-script and python alternatives; fixed one dispatch-1 blocker (numbered-sibling regex anchored to EOL instead of prefix-matching real heading text) and five non-blockers across both dispatches (first-colon frontmatter split, quote-stripping, bare-digit contiguous-run grouping, case-insensitive SKILL.md glob, shellcheck scope)

**Rationale**: PRD requires bash+jq matching existing release tooling; per-check functions give isolated fixture-testable violations; reviewer findings verified against real repo files (v0.1.3 heading structure, check-python-compat numbered list) before fixing

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: A missing, mistyped or empty skills-root passes silently. With `lint-skills skils`, the glob does not expand, `[ -d ]` skips it, and the script prints `lint-skills: 0 skills, 0 violations` and exits 0. A CI or release misconfiguration would show green. Fail loud when `$skills_root` is not a directory or has zero skill dirs.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: Starting a bare-digit run wipes the prefixed sibling groups. `group_prefix=() group_level=() group_text=() group_line=()` at lines 186-192 clears the shared arrays, including accumulated `Mode`/`Step` groups. For example, `## Mode 1`, then `### 1. Foo`, then `### Mode 2` loses the Mode 1 vs Mode 2 mismatch. The design groups prefixed headings by prefix token, and bare-digit runs must only reset their own group. Fix: keep bare-digit state in separate arrays, or delete only entries whose prefix is `__bare_digit_run__`. Consolidation folded two further findings into this row: the dead error branches in frontmatter handling (`frontmatter_value` ends in `2>/dev/null || true`, so `if ! name=$(...)` at lines 92-95 and `if ! raw=$(...)` at 128-131 can never run, and the same `|| true` hides a missing or unreadable file), and the absence of any regression test for the new executable logic.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: Case-insensitive counting does not match the file the checks read. On Linux, a dir holding only `skill.md` counts as 1 and passes `count_skill_md`. Every check then reads the hard-coded `$skill_dir/SKILL.md`, which does not exist, and reports a misleading `missing frontmatter or name: key`, with a stderr redirect error from the heading loop. For `>1`, the design says to use the lexically-first match, but the code always uses `SKILL.md`. Resolve the actual matched path once in the main loop and pass it to the checks.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: `check_references` applies backtick-form cleanup that the design does not specify. The `${path#*(}` strip and the `#fragment`/`?query` strip also run on backtick tokens (lines 231-234). A backticked token such as `scripts/run.sh (x)` or `references/a#b` is mangled, so it can give a false positive or false negative. The design strips the fragment and query only for link targets. Branch on the match form.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: `check_headings` runs about 63 lines (154-216), over the 50-line function limit. The numbered-sibling grouping (lines 179-212) could move into its own helper. Carl measured the same function at 65 lines and 5 nesting levels (R15, same defect).

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: The fixture checks are described as one-off runs and no regression tests ship with the diff. Retain the fixtures and assertions in a runnable shell test that covers the lint rules, release exit status, and manifest comparison. Carl raised the same gap (R16) and Alice's wording folded into R2.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: Consolidation listed the >50-line check_headings finding twice (R5 Alice, R15 Carl) and the missing-regression-test finding three times (R13 Bob, R16 Carl, plus Alice's wording folded into R2)

**Choice**: treated each pair as one multi-voice finding: R5 and R13 routed to rework, R15 and R16 ledgered as duplicates

**Rationale**: consolidate_findings.py did not merge them because the cited line numbers differ; discarding them as single-voice would drop findings two reviewers actually raised

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: Alice and Blake could not execute dev/bin/lint-skills: the warden hook refused every invocation, so their cycle-1 verdicts rest on static reading plus a clean shellcheck

**Choice**: accepted the degraded lenses and continued; Carl (external CLI, outside the hook) executed lint-skills, release-checks, the jq manifest steps and targeted bash repros, so the cycle carries executed evidence

**Rationale**: a sandboxed reviewer is graceful degradation, not a failed cycle; at least one lens ran the code and all four produced parseable output

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: Cycle 2 cap-out: 8 single-voice medium/low findings discarded to the settled-decisions ledger (R5-R12)

**Choice**: discarded as single-voice

**Rationale**: Phase 5 classification: a single-voice Medium or Low is discarded, never a task; each is ledgered so a re-raise is auto-dismissed

### [autonomous] 2026-12-13T09:34:21Z

**Decision**: Cycle 2 reached the rework cap (2/2) with one unresolved HIGH (R4) and three unresolved mediums (R1-R3)

**Choice**: deferred to batch end as cap-overflow; no third rework cycle

**Rationale**: autopilot cap-check exit 0: no finding classifies as a regression introduced by cycle-1 rework, so the loop-mode cap-out defers and the batch continues

### [deferred] 2026-12-13T09:34:21Z

**Decision**: R4: CI accepts a lowercase-only skill.md but dev/bin/release-checks still requires SKILL.md, so a case-only rename can pass CI on Linux and fail release (.github/workflows/lint.yml:12)

**Rationale**: rework cap reached with this finding unresolved

### [deferred] 2026-12-13T09:34:21Z

**Decision**: R1: resolve_skill_md pipes find | sort | head -n 1, which the PRD and the script convention forbid (dev/bin/lint-skills:71)

**Rationale**: rework cap reached with this finding unresolved

### [deferred] 2026-12-13T09:34:21Z

**Decision**: R2: the release-checks tests pass with or without the dev/bin/lint-skills call, so PRD task 4 acceptance is not pinned (dev/tests/lint-skills.test.sh:125)

**Rationale**: rework cap reached with this finding unresolved

### [deferred] 2026-12-13T09:34:21Z

**Decision**: R3: the manifest-version test re-implements the workflow jq comparison instead of executing it, so breaking the CI step cannot fail the test (dev/tests/lint-skills.test.sh:137)

**Rationale**: rework cap reached with this finding unresolved
