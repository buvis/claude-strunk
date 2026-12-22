---
default_model: opus
model_tier_rationale: each probe is a new predicate that must fail when its ruling is false, and the set must be equal to the skill text
---

# Probe the Python rulings outside the compat table

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, finding H1.

## Problem

`dev/bin/verify-compat` guards the Python compat table with probes. The other skills have no check of their facts, and that is where the wrong rulings were: the async line of `skills/python-testing/SKILL.md` came from the fact-check of v0.1.3 (`CHANGELOG.md:76`) and stayed wrong for seven months. A fact-check on 2026-12-22 counted about 38 checkable facts in `skills/python-testing/SKILL.md`, `skills/python-patterns/SKILL.md` and the prose of `skills/check-python-compat/SKILL.md`, and ran 33 of them by hand with throwaway scripts. Those scripts are gone with the session. Review cannot settle such facts: in batch 202612130934 four reviewers named four different wrong rows, and no consensus formed.

## Solution

Grow `dev/tests/rulings.test.sh` (created by PRD 00016) into the probe set for the Python rulings. Each probe runs the fact on the current tools and also checks that the skill still holds the sentence it guards, so a ruling cannot change with no change to its probe.

## Requirements

### Must have

- Probes run through `uv run --no-project` with `--with pytest --with pytest-asyncio` where pytest is needed, in a temporary directory, with no version pins: a new pytest that changes a fact must turn the check red.
- Each probe has two parts: (1) a run that fails if the fact is false; (2) an `rg -F` check that a short exact phrase of the ruling is in the skill file. A probe whose phrase is not found fails with the message "ruling text changed: update the probe or the ruling".
- Probes for `skills/python-testing/SKILL.md`, one for each of these rulings: patch where the name is used; `autospec=True` rejects a wrong call; `assert_awaited_once` against `assert_called_once` on an async mock; `yield` fixture teardown runs; `tmp_path` gives a path object; parametrize gives distinct test ids, and the automatic ids for string, integer and boolean values; `--strict-markers` (kept from PRD 00016); the config section `[tool.pytest.ini_options]` is read; the strict default of pytest-asyncio (kept from PRD 00016); `@pytest_asyncio.fixture` works in strict mode and a plain async fixture does not.
- Probes for `skills/python-patterns/SKILL.md`: one for each ruling in its "Traps" and typing sections that states a behavior of the language (for example: a mutable default argument is shared between calls; `X | Y` in an annotation works at run time). The implementer lists each ruling line of that file in the PRD's task report as "probed" or "taste, no probe", with the line number. No line stays without a disposition.
- Probes for the quick-reference rows in the prose of `skills/check-python-compat/SKILL.md`: each row agrees with the row of the same subject in `skills/check-python-compat/references/compat-table.md` (a text check; the table itself is covered by `dev/bin/verify-compat`).
- A fact that is found false while the probe is written is fixed in the skill in the same commit, with a "Fixed" entry in `CHANGELOG.md`.
- The file stays one bash script. If it passes 300 lines, the Python probe bodies move to a new file `dev/tests/ruling_probes.py` that the script runs; the script keeps the text checks.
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
- **Responsibility**: The rulings. They change only where a probe shows a false fact.
- **Exports**: none.

### Dependencies
- ruling probes: Depends on PRD 00016 (the file exists, and the corrected text is in the skills). Premise: `dev/tests/rulings.test.sh` exists and exits 0. If not, stop and report.
- Python skills: Depends on [ruling probes].

## Tasks

### Phase 0: Foundation
- [ ] Premise check, then add the probe helper (run part and text part, with the "ruling text changed" message) - Acceptance: one existing check of the file is moved to the helper and the script still exits 0; with the guarded phrase changed in a scratch copy of the skill, that probe fails with the message.

### Phase 1: Core
- [ ] Add the probes for `skills/python-testing/SKILL.md` (depends on: Phase 0) - Acceptance: `dev/tests/rulings.test.sh` exits 0; its output names one probe for each ruling listed under "Must have".
- [ ] Add the probes for `skills/python-patterns/SKILL.md` and write the disposition list - Acceptance: the script exits 0; the task report holds one row for each ruling line of the file, with "probed" or "taste, no probe".
- [ ] Add the text checks for the quick-reference rows of `skills/check-python-compat/SKILL.md` - Acceptance: the script exits 0; with one row's version changed in a scratch copy, the matching check fails.

### Phase 2: Integration
- [ ] Prove the probes bind (depends on: Phase 1) - Acceptance: for three probes of the implementer's choice, the fact part fails when the expected value in the probe is inverted; the task report names the three and the failure lines. Each inversion is reverted.

## Success Criteria

- `dev/tests/rulings.test.sh` exits 0 in under 60 seconds on a warm cache, and `dev/bin/release-checks` exits 0.
- Each ruling of the two Python skills that states a fact has a probe, or a recorded "taste" disposition.
- A change to a guarded sentence with no change to its probe fails the test.
