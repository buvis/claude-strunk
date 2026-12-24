---
default_model: opus
model_tier_rationale: the parity rules are new predicates, and the identity text is prose that users read
---

# Check the catalog facts and say what the plugin is

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, findings M6, M7 and M15.

## Problem

Product facts are copied by hand into the README table (`README.md:11-26`), `.claude-plugin/plugin.json:4`, `.claude-plugin/marketplace.json:10`, the central marketplace and the GitHub description. The checks look only at the skills directory: no script under `dev/bin` reads the README. The trigger table was corrected four times (commits d413dd3, f4f2ec3, 1837514 and e1e6047). Today the copies are wrong in one way: none of the descriptions names the three over-engineering skills or the doctrine hook that is on by default, so a user who updates from 0.2.0 gets new text in each session with no notice outside the CHANGELOG. `README.md:30` names the opt-out variable but not where to set it. Nothing says that the hook needs Python 3 on PATH (`hooks/hooks.json:8`). `README.md:39` says "each description below", and the table is above.

## Solution

Add one catalog check to the gate, written in Python (the gate already needs `uv`). Correct the identity text so that the check passes.

## Requirements

### Must have

- New script `dev/bin/check-catalog`, run with `uv run --no-project`, standard library only. It exits non-zero with one message for each violation:
  - each directory under `skills/` has exactly one row in the README skill table, and each row names a directory that exists;
  - each double-quoted phrase in a README row occurs in the `description` of that skill's frontmatter (the row may leave phrases out);
  - the `description` of `.claude-plugin/plugin.json` and the plugin `description` of `.claude-plugin/marketplace.json` each contain the word "minimalism";
  - `hooks/hooks.json` parses, and each script path in a hook command exists after `${CLAUDE_PLUGIN_ROOT}` is replaced with the repo root.
- The script takes an optional repo root argument (default: the repo of the script), so that a test can point it at a fixture tree.
- New test file `dev/tests/check-catalog.test.sh` with one fixture tree and one failing case for each rule above.
- `dev/bin/release-checks` calls `dev/bin/check-catalog` after `dev/bin/lint-skills`. `.github/workflows/lint.yml` runs the new test file.
- Identity text:
  - `.claude-plugin/plugin.json` description: `Code-craft skills for Claude Code: opinionated rulings for Python, Rust, and the web, plus an always-on build-minimalism doctrine and over-engineering review. Named after Strunk & White's Elements of Style.`
  - `.claude-plugin/marketplace.json` plugin description: `Opinionated code-craft rulings for Python, Rust, and the web, plus an always-on build-minimalism doctrine`
  - `README.md:7`: the tagline paragraph gains the sentence `It also injects a short build-minimalism doctrine into every session.`
  - `README.md:30`: append where the opt-out goes: `Set it in the `env` block of your Claude Code `settings.json`, or export it in the shell that starts Claude Code.` Add: `The hook needs `python3` on PATH; without it Claude Code reports a hook error at session start and injects nothing.`
  - `README.md` "Update" section gains: `Updating from 0.2.x adds the doctrine hook: every session then starts with the doctrine text unless you opt out.`
  - `README.md:39`: "each description below" becomes "each skill's description".
- `CHANGELOG.md` gains entries under `[Unreleased]`: "Changed" for the descriptions, "Fixed" for the README notes.
- Not in this PRD, because they are outside the repo: the central marketplace description and the GitHub repository description. The roadmap lists both as hand-off steps.

### Nice to have

- The check prints a one-line summary on success ("14 skills, 0 catalog violations").

## Implementation

### Module: catalog check
- **Location**: `dev/bin/check-catalog`, `dev/tests/check-catalog.test.sh`
- **Responsibility**: Parity between the skills, the README table, the manifests and the hook file.
- **Exports**: CLI `dev/bin/check-catalog [repo-root]`.
- **New symbols**: `check-catalog`, `check-catalog.test.sh`

### Module: release gate
- **Location**: `dev/bin/release-checks`, `.github/workflows/lint.yml`
- **Responsibility**: Calls the check and its test.
- **Exports**: none new.

### Module: identity text
- **Location**: `README.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `CHANGELOG.md`
- **Responsibility**: What the plugin says it is.
- **Exports**: none.

### Dependencies
- catalog check: No dependencies (foundation).
- identity text: Depends on [catalog check] (the "minimalism" rule fails until the text changes).
- release gate: Depends on [catalog check, identity text].

## Tasks

### Phase 0: Foundation
- [ ] Write `dev/tests/check-catalog.test.sh` and `dev/bin/check-catalog` - Acceptance: the test file exits 0 and has a failing fixture for each of the four rules; `dev/bin/check-catalog` on the unchanged repo exits non-zero and names only the two description rules.
- [ ] Stage both with `git add --chmod=+x` - Acceptance: `git ls-files -s dev/bin/check-catalog dev/tests/check-catalog.test.sh` shows mode 100755 for both.

### Phase 1: Core
- [ ] Apply the identity text edits and the CHANGELOG entries (depends on: Phase 0) - Acceptance: `dev/bin/check-catalog` exits 0; `jq -r .description .claude-plugin/plugin.json` contains "minimalism"; `rg -c "python3. on PATH" README.md` prints 1; `rg -c "description below" README.md` finds nothing.

### Phase 2: Integration
- [ ] Call the check from `dev/bin/release-checks` and add the test step to `.github/workflows/lint.yml` (depends on: Phase 1) - Acceptance: `rg -c "check-catalog" dev/bin/release-checks .github/workflows/lint.yml` prints 1 or more for each file; `dev/tests/lint-skills.test.sh` still exits 0 (its scratch copy of the gate needs the new script copied too; update its copy list).

## Success Criteria

- `dev/bin/release-checks` exits 0 and runs the catalog check.
- A new skill with no README row, or a README phrase that the frontmatter lacks, fails the gate.
- Each description of the plugin inside this repo names the doctrine.
