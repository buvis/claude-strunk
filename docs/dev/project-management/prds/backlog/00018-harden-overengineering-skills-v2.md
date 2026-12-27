---
default_model: opus
model_tier_rationale: the scan must recover real markers without turning every hit into a ledger row
---

# Correct the harvest-debt scan and ledger rules

Supersedes 00018 v1 at 9567ff0. Source: `docs/dev/project-management/reviews/00018-harden-overengineering-skills-v1-review-2.md` R1-R10 and `docs/dev/project-management/audit-results/agoge-2026-12-24.md` findings 3-6.
Batch 202612241334 ownership: 00025 975e83da20a3 (stall), 00026 739df18cba51 (false debt), 00027 a10a5ed384fe (docstrings).

## Problem

The command in `skills/harvest-debt/SKILL.md:17` finds the header at `dev/bin/release-checks:2` and misses a marker immediately after opening quotes. Lines 19-32 tell a model to count every comment hit and claim the opener works. The current docstring fixture has no quotes. Requiring a space after the colon also drops legacy comments.

## Solution

Keep one scan for candidates. Use context to decide which candidates describe shortcuts. Retain the completed v1 safety limits, smoke-test rule, credit, owner command, data warning and existing fixtures.

## Requirements

### Must have

- Change only the scan command at line 17 and the hit rules at lines 19-32 of the skill. Replace the universal debt claim to exclude ordinary comments. Replace the claim and warning about missed forms to match the tested scan.
- Keep one backticked `rg -n` command, hidden paths, the Git exclusion and both marker names. Keep indented lines and markers after other comment text. Match indented triple-single and triple-double Python quote openers with and without a raw prefix, and a leading star on a block comment continuation.
- Match compact and wrapped markers after comment prefixes, including `# strunk:note` and `// ponytail:` with the note on the next line. Keep a bare YAML key out. Keep the existing prose exclusion.
- Treat every hit as a candidate. Keep genuine shortcut notes, including legacy notes without a trigger. Drop header prose, quoted examples and YAML settings even if a comment sign matched. Keep the existing output format and data warning.
- Check candidate selection separately from the written ledger rule. For one real docstring shortcut, a quoted example, the release header and a YAML setting, state the expected ledger in the task report. Only the shortcut earns a row. A regex hit alone cannot prove a model's decision.
- Correct the obsolete scan limitation under Unreleased in `CHANGELOG.md` in the same commit as the skill and probes. No release task.

### Nice to have

- None.

## Implementation

### Module: harvest tests
- **Location**: `dev/tests/hooks.test.sh`
- **Responsibility**: Exercise the command extracted from the skill and guard the candidate rule in its text.
- **Exports**: `dev/tests/hooks.test.sh`

### Module: harvest skill
- **Location**: `skills/harvest-debt/SKILL.md`, `CHANGELOG.md`
- **Responsibility**: Find candidate markers and explain which ones to report.
- **Exports**: One scan command.

### Dependencies
- harvest tests: No dependencies (foundation).
- harvest skill: Depends on [harvest tests].

## Tasks

### Phase 0: Foundation
- [ ] Reproduce the scan and text failures in a scratch copy (no deps) - Acceptance: Recheck the premise that the existing scan misses quoted openers and the skill says “always real debt”. If false, stop and report. Run the new tests against v1 and record the failures for quoted openers, compact and wrapped comments, star continuation and the false rule. Keep the pre-existing positives and negatives green. Record the inputs in the task report and discard the scratch copy.

### Phase 1: Core
- [ ] Add the Phase 0 cases to the hook tests, then correct the scan, ledger rules and changelog together (depends on: Phase 0) - Acceptance: Recheck the old command and rule before editing. Stop and report drift. Observe the new tests fail on the old skill before fixing it. `dev/tests/hooks.test.sh` exits 0, including checks for the candidate instruction and exclusions. Record the four inputs and single expected ledger row. Verify one owner command and one data warning remain.

## Success Criteria

- `dev/bin/release-checks` exits 0. No other skill changes.
- Both delete-oriented skills still contain “Never list for deletion” and “smoke test”. The README retains the ponytail credit. No normal-mode or port-history text returns.
