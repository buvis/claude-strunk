---
design: skip
default_model: sonnet
model_tier_rationale: additive tests and wiring with named commands; a wrong change breaks a named test
---

# Run the tests in the release gate and test the untested lint rules

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, findings M4, M5, L3, L5 and L6.

## Problem

The release gate `dev/bin/release-checks:25-26` runs the linter and the compat probes, and no test. The four test files run only in CI (`.github/workflows/lint.yml:21-28`), which is after the push, and master is the install channel. So the hook, which is the only code that runs in each user session, can ship with its 600-byte limit or its isolated-mode flag broken. Five rules of `dev/bin/lint-skills` have no failing test: a mutation run on 2026-12-22 removed the description check, the reference check, the slash-command check, the skipped-level rule and the bare-digit sibling rule, and `dev/tests/lint-skills.test.sh` still passed. The probe manifest of `dev/bin/verify_compat_probes.py` carries a row-label field that the runner never reads (`dev/bin/verify_compat_probes.py:468-507` read only four other keys), and one value has drifted from the table. An empty doctrine file passes `dev/tests/hooks.test.sh`. Shellcheck covers 3 of 8 bash files (`.github/workflows/lint.yml:20`).

## Solution

Make the gate run the fast tests. Add a failing fixture for each untested rule. Delete the dead field. Add the two missing doctrine checks.

## Requirements

### Must have

- `dev/bin/release-checks` runs `dev/tests/hooks.test.sh` and `dev/tests/rulings.test.sh` after `dev/bin/verify-compat`. It does not run `dev/tests/lint-skills.test.sh`: that file runs a scratch copy of `dev/bin/release-checks`, and the call would recurse. Premise: `dev/tests/rulings.test.sh` exists (PRD 00016). If it does not, wire only `dev/tests/hooks.test.sh` and report.
- `dev/tests/lint-skills.test.sh` gains five cases, built with its existing `make_skill` helper. Each case makes one fixture skill and expects `dev/bin/lint-skills` to exit non-zero with the message of that rule:
  - a description that does not start with "Use when";
  - a description longer than 250 characters;
  - a backticked `references/` path that does not exist;
  - a slash-command instruction for the skill's own name;
  - a heading that skips a level (`##` to `####`), and a bare-digit heading run with one sibling at another level.
- `dev/tests/hooks.test.sh` gains two checks on `hooks/doctrine.txt`: the file is not empty, and it holds only ASCII bytes.
- `hooks/inject_doctrine.py:17` reads the file with `encoding="utf-8"`.
- `dev/bin/verify_compat_probes.py`: the `row` key is deleted from each entry of the manifest. No other key changes. Premise: `rg -c "\[.row.\]" dev/bin/verify_compat_probes.py` finds nothing before the edit; if it finds a read, stop and report.
- `dev/bin/verify-compat:28` pins the helper package to one version: `--with typing_extensions==<the version that uv resolves on the day of the change>`.
- `.github/workflows/lint.yml:20`: shellcheck also covers `dev/bin/release` and the test scripts under `dev/tests/`. Each new warning is fixed in the script, not silenced.
- No `CHANGELOG.md` entry: the change is build and test only.

### Nice to have

- None.

## Implementation

### Module: release gate
- **Location**: `dev/bin/release-checks`, `.github/workflows/lint.yml`
- **Responsibility**: The one gate that the release and CI share.
- **Exports**: Script `dev/bin/release-checks` (no arguments).

### Module: lint tests
- **Location**: `dev/tests/lint-skills.test.sh`
- **Responsibility**: A failing fixture for each lint rule.
- **Exports**: Script `dev/tests/lint-skills.test.sh` (no arguments).

### Module: hook
- **Location**: `hooks/inject_doctrine.py`, `dev/tests/hooks.test.sh`
- **Responsibility**: The doctrine hook and its tests.
- **Exports**: none new.

### Module: compat probes
- **Location**: `dev/bin/verify_compat_probes.py`, `dev/bin/verify-compat`
- **Responsibility**: The probe manifest and its driver.
- **Exports**: none new.

### Dependencies
- lint tests: No dependencies (foundation).
- hook: No dependencies.
- compat probes: No dependencies.
- release gate: Depends on [hook], and on PRD 00016 for `dev/tests/rulings.test.sh`.

## Tasks

### Phase 0: Foundation
- [ ] Add the five cases to `dev/tests/lint-skills.test.sh` - Acceptance: the script exits 0; with any one of the five rules removed from a scratch copy of `dev/bin/lint-skills`, the matching case fails (the task reports the five mutation results).
- [ ] Add the two doctrine checks and the encoding argument - Acceptance: `dev/tests/hooks.test.sh` exits 0; with an empty scratch doctrine file the "not empty" check fails.
- [ ] Delete the `row` key and pin the helper package - Acceptance: `rg -c '"row":' dev/bin/verify_compat_probes.py` finds nothing; `dev/tests/verify-compat-probes.test.sh` and `dev/tests/verify-compat-table-crosscheck.test.sh` exit 0; `rg -c "typing_extensions==" dev/bin/verify-compat` prints 1.

### Phase 1: Integration
- [ ] Call the two test files from `dev/bin/release-checks` (depends on: Phase 0) - Acceptance: `dev/tests/lint-skills.test.sh` gains one case that puts a failing stub at `dev/tests/hooks.test.sh` of its scratch copy and expects the scratch `dev/bin/release-checks` to exit non-zero; that case passes.
- [ ] Widen the shellcheck step - Acceptance: `rg -c "dev/bin/release |dev/tests/" .github/workflows/lint.yml` shows the new arguments on the shellcheck line; `shellcheck dev/bin/release dev/tests/hooks.test.sh dev/tests/lint-skills.test.sh dev/tests/rulings.test.sh dev/tests/verify-compat-probes.test.sh dev/tests/verify-compat-table-crosscheck.test.sh` exits 0, or the task reports that shellcheck is not installed and CI is the check.

## Success Criteria

- `dev/bin/release-checks` exits 0 and its output names the hook tests and the ruling tests.
- A release cannot ship a hook that `dev/tests/hooks.test.sh` rejects.
- Each rule of `dev/bin/lint-skills` has a test that fails when the rule is removed.
