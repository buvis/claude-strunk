---
design: skip
default_model: sonnet
model_tier_rationale: each deletion is named by its exact text; the one new line carries its final text
---

# Delete the lines that restate tool defaults

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, finding L4.

## Problem

The thesis of the plugin is that a skill holds only rulings that override a model default or flag a real trap (`README.md:28`). Some lines break it: they restate what the compiler or the mandated linter already reports, or they are a command list. The cost is real: the owner's private hook injected `skills/python-patterns/SKILL.md` about 6,308 times since 2026-07-17, and each delivery carries these lines. One toolchain line also breaks the doctrine's "no avoidable deps": `skills/python-patterns/SKILL.md:52` mandates three tools where one does the three jobs.

## Solution

Delete the lines listed below, by their text. Each deletion has its reason in the list, so nothing is thinned by judgement at run time. A migration on 2026-07-13 lost three rulings that had to be restored (commits `1837514`, `380f14c`); this PRD therefore names each line and forbids any other deletion.

## Requirements

### Must have

Line numbers are those of 2026-12-22 and can shift after PRDs 00016 to 00023. Find each line by its text. Premise for each item: the quoted text is still in the file. If it is not, skip that item and report it.

- `skills/python-patterns/SKILL.md`:
  - Delete the paragraph that starts with `` `snake_case` for modules, functions, variables. `` (line 23). Reason: a model's default; the kebab-case paragraph below it stays, because it is the real trap.
  - In the Traps block, delete the "Bare except" comment with its two code lines (lines 35-37) and the line `if value is None: ...` (line 45), with the blank line before each. Reason: the default rule set of ruff reports both (E722, E711). The mutable-default example, the `__slots__` comment and the name-mangling comment stay.
  - Delete the line that starts with ``Avoid `from module import *`.`` (line 48). Reason: ruff reports both by default (F403, E721).
  - Delete the section "Resources and laziness" with its one paragraph (lines 54-56). Reason: a model's default.
  - Replace the Toolchain paragraph (line 52). New:

    ```text
    **ruff** to format, sort imports and lint (`ruff format`, `ruff check`). Type annotations on every function signature — no exceptions for "obvious" returns.
    ```

- `skills/rust-patterns/SKILL.md`:
  - Delete the Naming table (lines 47-52: the header row, the separator row and the four rows). Reason: the compiler warns on each case by default. Rename the heading `## Naming` to `## Module layout`; the paragraph that starts with "Organize modules by" stays under it, and its clause ``each with its own `mod.rs` `` becomes `each its own module directory`.
  - Delete the bullet that starts with `` `let` by default `` (line 58). Reason: the compiler warns on an unused `mut`.
- `skills/rust-testing/SKILL.md`: delete the section "Commands" with its code block (lines 30-41). Reason: a command list that `cargo test --help` prints.
- `skills/web-performance/SKILL.md`: delete the section "Checklist" (lines 47-53). Reason: each item repeats a ruling of the sections above.
- No other line of any skill is deleted or reworded.
- If a deleted line is guarded by a probe of `dev/tests/rulings.test.sh`, delete that probe in the same commit.
- `README.md` and the frontmatter descriptions do not change. `skills/python-patterns/SKILL.md:3` still names "naming": the kebab-case ruling stays.
- `CHANGELOG.md` gains "Changed" entries under `[Unreleased]`: one for each of the four skills, and the ruff line as its own entry, because it changes advice.

### Deviations (2026-12-24, build)

- Not deleted: `if value is None: ...` and the `from module import *` / `type(x) ==` line. Ruff 0.17.8 with no config does not report E711, E721 or F403, so the reason given above is false.
- The new Toolchain line says `ruff check --fix`, not `ruff check`: only `--fix` sorts imports.

### Nice to have

- None.

## Implementation

### Module: skills
- **Location**: `skills/python-patterns/SKILL.md`, `skills/rust-patterns/SKILL.md`, `skills/rust-testing/SKILL.md`, `skills/web-performance/SKILL.md`
- **Responsibility**: The rulings. Only the named lines change.
- **Exports**: none.

### Module: ruling probes and changelog
- **Location**: `dev/tests/rulings.test.sh`, `CHANGELOG.md`
- **Responsibility**: Probes follow the text; the change record.
- **Exports**: none.

### Dependencies
- skills: No dependencies inside this PRD. It runs after PRD 00021, so that a probe protects each ruling that stays.
- ruling probes and changelog: Depends on [skills].

## Tasks

### Phase 0: Foundation
- [ ] Record the size of each of the four files before the change (`rg -c "" <file>`) in the task report - Acceptance: four numbers are in the report.

### Phase 1: Core
- [ ] Apply the edits to `skills/python-patterns/SKILL.md` (depends on: Phase 0) - Acceptance: `rg -c "black|isort|Bare except|is None|import \*|Resources and laziness" skills/python-patterns/SKILL.md` finds nothing; `rg -c "kebab-case|Mutable default|__slots__|name-mangled" skills/python-patterns/SKILL.md` prints 4 or more.
- [ ] Apply the edits to `skills/rust-patterns/SKILL.md` and `skills/rust-testing/SKILL.md` - Acceptance: `rg -c "SCREAMING_SNAKE_CASE|let mut|mod.rs" skills/rust-patterns/SKILL.md` finds nothing; `rg -c "Module layout|domain, not by type" skills/rust-patterns/SKILL.md` prints 2; `rg -c "^## Commands|nocapture" skills/rust-testing/SKILL.md` finds nothing.
- [ ] Apply the edit to `skills/web-performance/SKILL.md` - Acceptance: `rg -c "^## Checklist" skills/web-performance/SKILL.md` finds nothing.
- Each of the three tasks above adds the `CHANGELOG.md` entries of its skills in its own commit - Acceptance at the end of the phase: `rg -n "ruff" CHANGELOG.md` shows a new line above the `## [0.3.0]` heading.

### Phase 2: Integration
- [ ] Check that nothing else changed (depends on: Phase 1) - Acceptance: `git diff --stat HEAD~ -- skills` (or the range of this PRD's commits) names only the four files; the count of removed lines equals the sum of the items above within 4 lines (blank lines), and the count of added lines is 3 or less; `dev/tests/rulings.test.sh` and `dev/bin/lint-skills` exit 0.

## Success Criteria

- `dev/bin/release-checks` exits 0.
- The four files are shorter by about 40 lines in total, and no ruling outside the list is gone.
