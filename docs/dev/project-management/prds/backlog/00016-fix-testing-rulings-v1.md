---
design: skip
default_model: sonnet
model_tier_rationale: transcription - each edit carries its exact final text, and each acceptance is a command
---

# Fix the wrong and conflicting rulings in the testing and Rust skills

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, findings H1, M2 and L1.

## Problem

Three shipped rulings are wrong, and four conflict with the doctrine that the same plugin injects. `skills/python-testing/SKILL.md:35` says an unmarked async test is "silently not collected"; on pytest 9.2.0 with pytest-asyncio it is collected and fails, and on pytest 8.3.5 it is skipped with a warning (both run on 2026-12-22). `skills/e2e-testing/SKILL.md:38-39` starts the response wait after the action, which is a race. `skills/rust-patterns/SKILL.md:61` shows a format string that does not compile for a path buffer. `skills/python-testing/SKILL.md:8`, `skills/rust-testing/SKILL.md:8`, `skills/rust-testing/SKILL.md:16` and `skills/e2e-testing/SKILL.md:26` demand TDD or a blanket coverage target, while `hooks/doctrine.txt:1` asks for one runnable check. The owner's private hook delivered the Python testing skill about 3,283 times since 2026-07-17, so agents read these lines daily.

## Solution

Replace the lines with the exact texts below. Add one test file that runs the two pytest facts on the current pytest, so the corrected lines have a check.

## Requirements

### Must have

Each "New" block is the full final text of the line or lines.

- `skills/python-testing/SKILL.md` line 8. New:

  ```text
  Every new behavior and every bug fix ships a test that would catch its regression; for a bug fix, watch the test fail once against the old code. One behavior per test. No logic in tests. No blanket coverage target: coverage is a lens for finding untested logic, and critical paths (money, auth, data loss) deserve near-full coverage.
  ```

- `skills/python-testing/SKILL.md` line 30. New:

  ```text
  - `--strict-markers` so a typo'd marker fails instead of passing with only a `PytestUnknownMarkWarning`.
  ```

- `skills/python-testing/SKILL.md` line 35. New:

  ```text
  - Default mode is `strict`: an async test with no `@pytest.mark.asyncio` does not run. pytest 8.4+ fails it ("async def functions are not natively supported"); older pytest skips it with a warning. Set `asyncio_mode = "auto"` in `[tool.pytest.ini_options]` to drop the per-test marker.
  ```

- `skills/python-patterns/SKILL.md` line 14, second cell. New cell text: `Runtime syntax since 3.10; clearer.` The 3.9 caveat goes: 3.9 is past its end of life.
- `skills/rust-testing/SKILL.md` line 8. New:

  ```text
  Every new behavior and every bug fix ships a test that would catch its regression. Unit tests in a `#[cfg(test)] mod tests`; integration tests in `tests/`. No blanket coverage target: read the uncovered lines, hold critical business logic near 100%, and exclude generated and FFI code.
  ```

- `skills/rust-testing/SKILL.md` line 16. New:

  ```text
  - **Coverage:** `cargo llvm-cov` (install via `taiki-e/install-action` in CI) and read the uncovered lines. Gate with `--fail-under-lines <N>` only on a crate whose critical paths justify a number.
  ```

- `skills/rust-patterns/SKILL.md` line 61: the example becomes `.with_context(|| format!("failed to read {}", path.display()))?`. The rest of the line stays.
- `skills/e2e-testing/SKILL.md` line 13: append the sentence `Start the wait before the action that triggers the request, and await it after.`
- `skills/e2e-testing/SKILL.md` line 26: `it supplements coverage targets` becomes `it supplements unit tests`.
- `skills/e2e-testing/SKILL.md` lines 37-40. New:

  ```typescript
    async search(q: string) {
      const response = this.page.waitForResponse(r => r.url().includes('/api/search'))
      await this.searchInput().fill(q)
      await response
    }
  ```

- `skills/e2e-testing/SKILL.md` lines 59-62: add `{ name: 'firefox', use: devices['Desktop Firefox'] },` and `{ name: 'webkit', use: devices['Desktop Safari'] },` after the chromium line, so the config agrees with line 23.
- New test file `dev/tests/rulings.test.sh`, in the style of `dev/tests/hooks.test.sh` (`set -euo pipefail`, `mktemp -d` with a cleanup trap, a pass and fail count, exit non-zero on a failure). It runs pytest through `uv run --no-project --with pytest --with pytest-asyncio` in a temporary directory:
  - an unmarked `async def` test with a false assertion: the output has `collected 1 item` and does not have `1 passed`;
  - the same test with `-o asyncio_mode=auto`: the output has `1 failed` and the assertion error, which proves the test ran;
  - a test with a mistyped marker and no flag: exit code 0 and the output has the unknown-mark warning of pytest; with `--strict-markers`: exit code non-zero.
- The test file also checks the text: `rg -F` finds `does not run. pytest 8.4+ fails it` and the name of the unknown-mark warning (as in the new line 30) in `skills/python-testing/SKILL.md`, and does not find `silently not collected`.
- `.github/workflows/lint.yml` gains one step that runs `dev/tests/rulings.test.sh`.
- `CHANGELOG.md` gains one "Fixed" entry for each changed skill under `[Unreleased]`, in the same commit as the skill change.

### Nice to have

- None.

## Implementation

### Module: testing and Rust skills
- **Location**: `skills/python-testing/SKILL.md`, `skills/python-patterns/SKILL.md`, `skills/rust-testing/SKILL.md`, `skills/rust-patterns/SKILL.md`, `skills/e2e-testing/SKILL.md`
- **Responsibility**: The rulings. Only the lines named above change.
- **Exports**: none.

### Module: ruling probes
- **Location**: `dev/tests/rulings.test.sh`, `.github/workflows/lint.yml`
- **Responsibility**: Run the two pytest facts and bind them to the skill text.
- **Exports**: Script `dev/tests/rulings.test.sh` (no arguments).
- **New symbols**: `rulings.test.sh`

### Module: changelog
- **Location**: `CHANGELOG.md`
- **Responsibility**: User-visible record of the corrected rulings.
- **Exports**: none.

### Dependencies
- ruling probes: No dependencies (foundation). Written first, so the async check fails once against the old text.
- testing and Rust skills: Depends on [ruling probes].
- changelog: Depends on [testing and Rust skills].

## Tasks

### Phase 0: Foundation
- [ ] Write `dev/tests/rulings.test.sh` with the four pytest cases and the three text checks - Acceptance: against the unchanged skills the script exits non-zero and names the text checks as failed, and the four pytest cases pass.
- [ ] Stage it with `git add --chmod=+x dev/tests/rulings.test.sh` - Acceptance: `git ls-files -s dev/tests/rulings.test.sh` shows mode 100755.

### Phase 1: Core
- [ ] Apply the three edits to `skills/python-testing/SKILL.md` and the one edit to `skills/python-patterns/SKILL.md` (depends on: Phase 0) - Acceptance: `dev/tests/rulings.test.sh` exits 0; `rg -c "Coverage target 80%" skills/python-testing/SKILL.md` finds nothing; `rg -c "3\.9" skills/python-patterns/SKILL.md` finds nothing.
- [ ] Apply the two edits to `skills/rust-testing/SKILL.md` and the one edit to `skills/rust-patterns/SKILL.md` - Acceptance: `rg -c "Coverage target 80%|fail-under-lines 80" skills/rust-testing/SKILL.md` finds nothing; `rg -F "path.display()" skills/rust-patterns/SKILL.md` finds one line.
- [ ] Apply the four edits to `skills/e2e-testing/SKILL.md` - Acceptance: `rg -n "waitForResponse|fill\(q\)" skills/e2e-testing/SKILL.md` shows the `waitForResponse` line of the page object before the `fill(q)` line; `rg -c "coverage targets" skills/e2e-testing/SKILL.md` finds nothing; `rg -c "Desktop Firefox|Desktop Safari" skills/e2e-testing/SKILL.md` prints 2.
- [ ] Add the step to `.github/workflows/lint.yml` - Acceptance: `rg -c "rulings.test.sh" .github/workflows/lint.yml` prints 1.
- Each of the three skill tasks above adds the `CHANGELOG.md` entries of its skills in its own commit - Acceptance at the end of the phase: `rg -n "python-testing|python-patterns|rust-testing|rust-patterns|e2e-testing" CHANGELOG.md` shows five new lines above the `## [0.3.0]` heading.

## Success Criteria

- `dev/tests/rulings.test.sh` and `dev/bin/release-checks` exit 0.
- No skill states a blanket coverage number or a TDD mandate: `rg -n "80%|TDD:" skills` finds nothing.
- The release is not part of this PRD. A person runs `dev/bin/release patch` after PRDs 00016 and 00017.
