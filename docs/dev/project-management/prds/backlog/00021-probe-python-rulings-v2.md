---
default_model: opus
model_tier_rationale: each probe is a new predicate that must fail when its ruling is false, and the set must be equal to the skill text
---

# Probe the Python rulings outside the compat table

Supersedes 00021 v1 at 9567ff0. Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md` H1 and `docs/dev/project-management/designs/00021-probe-python-rulings-v1-design.md` review log, dispatch 3. Use a fresh design. The old probe list predates 00024.

## Problem

The release gate checks the compat table and a few Python facts. A ruling can still change its meaning while a matching substring survives. The last design review stopped on that gap. The shell checks and Ruff probe now share the script, and the bare-except and generator examples are gone.

## Solution

Bind each current Python fact to its full text and an executable probe. Preserve existing assertions, skip reporting and the web and shell sections. Use the current skill files as the inventory.

## Requirements

### Must have

- Probes run through `uv run --no-project` with `--with pytest --with pytest-asyncio` where pytest is needed, in a temporary directory, with no version pins: a new pytest that changes a fact must turn the check red.
- Each probe has two parts: (1) a run that fails if the fact is false; (2) an exact whole-line check with `rg -F -x -q --`, including punctuation and bullet or table delimiters. Match a multiline ruling as one contiguous ordered block, including its line boundaries. A probe whose phrase is not found fails with the message "ruling text changed: update the probe or the ruling".
- Probes for `skills/python-testing/SKILL.md`, one for each of these rulings: patch where the name is used; `autospec=True` rejects a wrong call; `assert_awaited_once` against `assert_called_once` on an async mock; `yield` fixture teardown runs; `tmp_path` gives a path object; parametrize gives distinct test ids, and the automatic ids for string, integer and boolean values; `--strict-markers` (kept from PRD 00016); the config section `[tool.pytest.ini_options]` is read; the strict default of pytest-asyncio (kept from PRD 00016); `@pytest_asyncio.fixture` works in strict mode and a plain async fixture does not.
- Probes for `skills/python-patterns/SKILL.md`: one for each ruling in its "Traps" and "Idioms that earn their place" sections that states a behavior of the language (for example: a mutable default argument is shared between calls; `X | Y` in an annotation works at run time). Include the naming and environment facts and the existing Ruff probe. List each ruling line of both skills by number as "probed" or "taste, no probe". For a probed line with a historical threshold, distinguish what ran from what needs a dated facts check. Do not restore examples removed by 00024.
- Probes for the quick-reference rows in the prose of `skills/check-python-compat/SKILL.md`: each row agrees with the row of the same subject in `skills/check-python-compat/references/compat-table.md` (a text check; the table itself is covered by `dev/bin/verify-compat`).
- For a false fact, reproduce the failure first. Name the exact line and reason in the task report and correct only that fact with its probe and a Fixed entry in `CHANGELOG.md` in the same commit. In particular, check the import-sort claim at `skills/python-patterns/SKILL.md:46` with a project selection that excludes import sorting. A project with only F rules left imports unsorted in the recovery check. Test `ruff check --extend-select I --fix` with that configuration and with no config, and correct the command on line 46 and its existing changelog claim if reproduced.
- The script already exceeds 300 lines. Run Python probe bodies from `dev/tests/ruling_probes.py`. Keep text checks in the Bash script. Run the probes independently of the caller’s working directory.
- Run time: the whole file runs in under 60 seconds on a warm `uv` cache.

### Nice to have

- A summary line: "N probes, 0 failures".

## Implementation

### Module: ruling probes
- **Location**: `dev/tests/rulings.test.sh`, `dev/tests/ruling_probes.py`
- **Responsibility**: Run each Python ruling that states a fact, and bind it to the skill text.
- **Exports**: Script `dev/tests/rulings.test.sh` (no arguments).
- **New symbols**: `ruling_probes.py`

### Module: Python skills
- **Location**: `skills/python-testing/SKILL.md`, `skills/python-patterns/SKILL.md`, `skills/check-python-compat/SKILL.md`, `CHANGELOG.md`
- **Responsibility**: Correct only disproved facts. Date any unprobeable historical clause after checking its source.
- **Exports**: none.

### Dependencies
- ruling probes: Depends on PRD 00016 (the file exists, and the corrected text is in the skills). Premise: `dev/tests/rulings.test.sh` exists and exits 0. If not, stop and report.
- Python skills: Depends on [ruling probes].

## Tasks

### Phase 0: Foundation
- [ ] Add the probe helper and migrate one existing check (no deps) - Acceptance: Recheck the premise in Dependencies and confirm the Python probe file is absent. Stop and report drift. The unchanged skill passes. In scratch copies, a prefix, a suffix and a change inside a guarded line each fail with the required text-change message.

### Phase 1: Core
- [ ] Add the probes for `skills/python-testing/SKILL.md` (depends on: Phase 0) - Acceptance: `dev/tests/rulings.test.sh` exits 0; its output names a probe for each listed pytest ruling. Recheck the text before any correction and stop on drift.
- [ ] Add the probes for `skills/python-patterns/SKILL.md` and write the disposition list (depends on: Phase 0) - Acceptance: Recheck each cited ruling before editing it. Stop and report drift. The script exits 0. Record both Ruff cases and one row per ruling line of both skills. Reorder and separately split the two lines of the slots comment in scratch copies. Each change fails with the text-change message.
- [ ] Add the text checks for the quick-reference rows of `skills/check-python-compat/SKILL.md` (depends on: Phase 0) - Acceptance: the script exits 0; with one row's version changed in a scratch copy, the matching check fails.

### Phase 2: Integration
- [ ] Prove the probes bind (depends on: Phase 1) - Acceptance: for three probes of the implementer's choice, the fact part fails when the expected value in the probe is inverted; the task report names the three and the failure lines. Each inversion is reverted.

## Success Criteria

- `dev/tests/rulings.test.sh` exits 0 in under 60 seconds on a warm cache, and `dev/bin/release-checks` exits 0.
- Each ruling of the two Python skills that states a fact has a probe. Record and date historical limits that the current tools cannot exercise. Keep dated evidence in the skill per invariant 1. Only preferences get "taste, no probe".
- A change to a guarded sentence with no change to its probe fails the test. No release task.
