---
default_model: opus
model_tier_rationale: a new skill is prose that users read, and each fact in it needs a probe that can fail
---

# Add a shell-patterns skill

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, "Top 3 wins for the user", win 3.

## Problem

The plugin has no lane for shell scripts, and agents write bash in most of the owner's repos, this one included (five scripts under `dev/bin`, five test scripts under `dev/tests`). The reviews of this repo's own bash found the same traps again and again: a pipe to the head command under the pipefail option (`docs/dev/project-management/reviews/202612130934-triage.md:17`), a fixed name under the temporary directory (`docs/dev/project-management/reviews/202612130934-triage.md:26`), a sort that depends on the locale (`docs/dev/project-management/reviews/202612130934-triage.md:96`), a change of directory that obeys an inherited search path (`docs/dev/project-management/reviews/202612130934-triage.md:97`), and no run under the bash 3.2 of macOS (`docs/dev/project-management/reviews/202612130934-triage.md:102`). Each is a trap that a model walks into without help, so the skill passes the thesis of `README.md:28`.

## Solution

Add one skill file in the house style (a lead line, a rule table, short lists) with the rulings below, a probe for each ruling that states a fact, a README row and a CHANGELOG entry.

## Requirements

### Must have

- New file `skills/shell-patterns/SKILL.md`. Frontmatter `name: shell-patterns`. The description starts with "Use when", is 250 characters or shorter, and names the triggers: edits of `.sh` and `.bash` files, "bash", "shell script", "shellcheck", "set -e".
- The body is 60 lines or shorter and holds these rulings, each with its reason in one clause:
  1. Start with `#!/usr/bin/env bash` and `set -euo pipefail`.
  2. Under `pipefail`, a pipe into the head command can kill the writer with exit 141. Read the first line with `read`, or let the reader take the whole stream.
  3. `grep -c` and `grep -q` exit 1 on no match, which ends a script under `set -e`. Write `|| true` where "no match" is a valid result.
  4. `local name=$(command)` hides the exit status of the command. Declare first, then assign.
  5. Temporary files: `mktemp -d` and a `trap` that removes it on EXIT. Never a fixed name under the temporary directory.
  6. Go to the script's own directory with `CDPATH='' cd -- "$(dirname -- "$0")"`. An inherited `CDPATH` sends a relative `cd` elsewhere.
  7. `LC_ALL=C sort` when the order is compared or stored.
  8. macOS ships bash 3.2: no mapfile builtin, no associative arrays, no `${var,,}`. Use them only in a script that states "needs bash 4" and checks the version.
  9. Quote each expansion. Build argument lists in arrays and pass `"${args[@]}"`.
  10. `printf '%s\n'`, not `echo`, for data that can start with a dash or hold a backslash.
  11. Run `shellcheck` in CI and fix each warning in the script.
- No ruling beyond the eleven. A line that restates what `shellcheck` reports by default and that a model already does is left out.
- `dev/tests/rulings.test.sh` gains one probe for each of rulings 2, 3, 4, 6, 7 and 10. Each probe runs a small bash snippet in a temporary directory, fails if the fact is false, and checks with `rg -F` that the skill holds a short exact phrase of the ruling. Ruling 8 is probed only when `/bin/bash --version` reports 3.x; on other hosts the probe reports "skipped: no bash 3.2" and the count of skipped probes is in the summary line.
- `README.md`: the skill table gains a row for the new skill; the tagline at `README.md:7` and the descriptions keep their text (shell is covered by "code-craft"; no change).
- `CHANGELOG.md` gains an "Added" entry under `[Unreleased]`.

### Nice to have

- None.

## Implementation

### Module: shell-patterns skill
- **Location**: `skills/shell-patterns/SKILL.md`
- **Responsibility**: The shell rulings.
- **Exports**: none.
- **New symbols**: `shell-patterns`

### Module: ruling probes
- **Location**: `dev/tests/rulings.test.sh`
- **Responsibility**: A probe for each shell ruling that states a fact.
- **Exports**: Script `dev/tests/rulings.test.sh` (created by PRD 00016).

### Module: docs
- **Location**: `README.md`, `CHANGELOG.md`
- **Responsibility**: The catalog row and the change record.
- **Exports**: none.

### Dependencies
- ruling probes: Depends on PRD 00016 (the file) and PRD 00021 (the probe helper). Premise: `dev/tests/rulings.test.sh` exists. If the helper of PRD 00021 is absent, write the probes in the style of the checks that the file has.
- shell-patterns skill: Depends on [ruling probes].
- docs: Depends on [shell-patterns skill]. If `dev/bin/check-catalog` exists (PRD 00020), it must exit 0.

## Tasks

### Phase 0: Foundation
- [ ] Write the six fact probes in `dev/tests/rulings.test.sh` - Acceptance: the fact part of each probe passes; the text part of each fails, because the skill does not exist yet.

### Phase 1: Core
- [ ] Write `skills/shell-patterns/SKILL.md`, with its README row and its CHANGELOG entry in the same commit (depends on: Phase 0) - Acceptance: `dev/bin/lint-skills` exits 0; `dev/tests/rulings.test.sh` exits 0; `rg -c "" skills/shell-patterns/SKILL.md` prints 60 or less; `rg -c "shell-patterns" README.md` prints 1 or more; `rg -n "shell-patterns" CHANGELOG.md` shows a line above the `## [0.3.0]` heading.

## Success Criteria

- `dev/bin/release-checks` exits 0 with 15 skills.
- Each of the six probed rulings fails its probe when the expected result in the probe is inverted (the task report names the six failure lines; each inversion is reverted).
- The scripts under `dev/bin` and `dev/tests` of this repo break none of the eleven rulings, or the task report lists each break with its line. A fix of those scripts is not part of this PRD.
