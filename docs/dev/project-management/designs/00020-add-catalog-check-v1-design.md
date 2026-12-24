# 00020 add catalog check - design

## Architecture fit

The check is one more step of the single gate, `dev/bin/release-checks`, which the release and CI share. It is dev tooling under `dev/bin/` with its test under `dev/tests/`. Nothing here runs in a user's session.

## Module placement

- New: `dev/bin/check-catalog` (Python, mode 100755), `dev/tests/check-catalog.test.sh` (bash, mode 100755).
- Edit: `dev/bin/release-checks` (one call, header comment), `.github/workflows/lint.yml` (test step, shellcheck list), `dev/tests/lint-skills.test.sh` (scratch repo), `docs/invariants.md` (row 2).
- Edit (identity text): `README.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `CHANGELOG.md`.

## Interfaces & contracts

CLI: `dev/bin/check-catalog [repo-root]`. Default root: two levels above the script file (`Path(__file__).resolve().parents[2]`). Shebang, exactly: `#!/usr/bin/env -S uv run --no-project --script`. Standard library only.

Output: each violation is one line on stdout, `<repo-relative path>: <message>`. Exit 1 when there is at least one violation, else exit 0 and print `check-catalog: <n> skills, 0 catalog violations`, where `<n>` counts the directories under `skills/`. A missing or unparseable input file is a violation line, never a traceback.

Rules:

1. Rows. Within the `## What's inside` section (up to the next `## ` heading), the table block starts at the first line that contains `|` and is followed by a separator line (only `|`, `-`, `:` and spaces, with at least one `-`); that first line is the header. The block ends at the first blank line or at the end of the section. Every line of the block after the separator is a data row, with or without a leading or trailing `|`. A line outside the block, in the section, that starts with `|` is the violation `README.md: table row outside the skill table: <line>`. No block at all is `README.md: no skill table under "## What's inside"`. A row's first cell is the stripped line, minus one leading `|` if present, up to the next `|`, stripped. It must be exactly one backticked name, matching ``^`([^`]+)`$``; otherwise the violation is `README.md: table row has no backticked skill name: <line>` and the row counts for no skill. A skill is a directory directly under `skills/` whose name does not start with `.`. Violations: `README.md: no table row for skill '<name>'`, `README.md: more than one table row for skill '<name>'`, `README.md: table row '<name>' names no directory under skills/`.
2. Phrases. For each row with a matching directory, each match of `"([^"]+)"` in the row is a substring of the `description:` line of the frontmatter of `skills/<name>/SKILL.md` (the lines between the first two `---` lines; value split on the first colon and stripped). Only a plain (unquoted) one-line scalar is supported: a value that starts with `"` or `'` is the violation `skills/<name>/SKILL.md: quoted description is not supported`, and that row's phrases are not checked. The value ends before the first `#` that follows a space or tab (`re.split(r"[ \t]#", value, maxsplit=1)[0]`), so a comment cannot satisfy a phrase (`"#[test]"` in `rust-testing` stays, since no space precedes its `#`). Case-sensitive. Violation: `README.md: row '<name>' phrase "<phrase>" is not in the skill description`. No readable description: `skills/<name>/SKILL.md: no frontmatter description`.
3. Manifests. `.claude-plugin/plugin.json` key `description`, and `plugins[].description` of `.claude-plugin/marketplace.json` (each entry), contain `minimalism` (case-sensitive). Violation: `<path>: plugin description does not contain "minimalism"`. The top-level marketplace `description` is not checked. Invalid JSON or wrong shape: `<path>: <reason>`.
4. Hook file. `hooks/hooks.json` parses. In each `hooks.<event>[].hooks[].command` string, split with `shlex.split`, each token that contains `${CLAUDE_PLUGIN_ROOT}` names a file that exists after that text is replaced with the repo root. Violations: `hooks/hooks.json: <reason>` (parse or shape), `hooks/hooks.json: script path '<token>' does not exist` (token as written).

Gate: `dev/bin/release-checks` runs `dev/bin/check-catalog` on the line after `dev/bin/lint-skills`. Its header comment names the catalog check. `.github/workflows/lint.yml` adds a step `check-catalog regression tests` that runs `dev/tests/check-catalog.test.sh`, and adds that file to the `shellcheck` list.

`dev/tests/check-catalog.test.sh`: builds a minimal clean fixture tree (one skill, a README table, both manifests, `hooks/hooks.json` and its script), asserts exit 0 on it, then for each rule breaks one thing in a fresh copy and asserts exit 1 and the message. Cases: missing row, extra row, duplicate row, a row whose name has no backticks, a row with no leading pipe that names no directory (a valid pipe-free row passes), a row after a blank line, phrase not in description, phrase only in a YAML comment of the description line, a quoted description, plugin.json without the word, marketplace plugin description without the word, unparseable hooks.json, missing hook script, two violations reported in one run.

`dev/tests/lint-skills.test.sh`: the scratch repo also gets `dev/bin/check-catalog` (copied, `chmod +x`), a `README.md` with a `## What's inside` row for `check-python-compat`, and `hooks/hooks.json` with the script it names. One added `assert_release_checks` case: a README row for a skill that does not exist fails with `names no directory`. The header comment names the new gate.

Identity text, verbatim:

- `plugin.json` `description`: `Code-craft skills for Claude Code: opinionated rulings for Python, Rust, and the web, plus an always-on build-minimalism doctrine and over-engineering review. Named after Strunk & White's Elements of Style.`
- `marketplace.json` `plugins[0].description`: `Opinionated code-craft rulings for Python, Rust, and the web, plus an always-on build-minimalism doctrine`
- `README.md` tagline paragraph (line 7) gains the sentence: `It also injects a short build-minimalism doctrine into every session.`
- `README.md` doctrine paragraph (line 30) gains, at the end: ``Set it in the `env` block of your Claude Code `settings.json`, or export it in the shell that starts Claude Code. The hook needs `python3` on PATH; without it Claude Code reports a hook error at session start and injects nothing.``
- `README.md` "Update" section gains: `Updating from 0.2.x adds the doctrine hook: every session then starts with the doctrine text unless you opt out.`
- `README.md` line 39: `each description below` becomes `each skill's description`.
- `CHANGELOG.md` `[Unreleased]`: under `### Changed`, the plugin descriptions now name the build-minimalism doctrine; under `### Fixed`, the README says where to set the opt-out, that the hook needs `python3`, and what an update from 0.2.x adds.

`docs/invariants.md` row 2: keep status `partly`; the check column adds that `dev/bin/check-catalog` compares the README table, the manifest descriptions and the hook file with the repo; the gap column keeps only the copies outside this repo (`buvis/agent-skills`, the central marketplace, the GitHub description).

## Data flow

`release-checks` changes to the repo root and runs `check-catalog`, which reads the skill directories, frontmatters, README, both manifests and the hook file, collects all violations, prints them and exits. `set -e` stops the gate on exit 1.

## Reuse inventory

- `dev/bin/release-checks` (gate): add one line. `jq` already validates the manifests there.
- `dev/bin/lint-skills` `frontmatter_value`: the same frontmatter rule, in bash. Not importable from Python; the Python script repeats the few lines. lint-skills runs first, so the frontmatter shape is already validated when the gate reaches this check.
- `dev/tests/lint-skills.test.sh` `assert_exit` / `assert_output_contains`: copy the two helpers into the new test (each test file is standalone by convention).
- `rg -n "README|hooks.json|marketplace" dev/bin`: no existing parity check beyond the version comparison.

## Alternatives considered

1. Smallest diff: a few `jq` and `rg` lines inside `release-checks`. Rejected: the PRD asks for a separate script with a root argument for fixtures, and quoted-phrase parsing in bash is brittle.
2. Python script with standard library only (chosen): testable on a fixture tree, no dependency.
3. Generate the README table from frontmatter. Rejected: rows are deliberately shorter than descriptions and carry hand-written notes.

## Risks & edge cases

- `uv run` without `--script` treats a file with no `.py` suffix as a command and would run the shebang again; `--script` is required.
- A renamed `## What's inside` heading makes every skill report a missing row, which fails loud.
- A script path written without `${CLAUDE_PLUGIN_ROOT}` is not checked.
- Likely next changes: PRD 00023 adds a skill (row enforced automatically); a second hook (covered); more manifest entries (each is checked).
- Master is the install channel: commits that touch `.claude-plugin/` are released by the owner afterwards. The loop never releases.

## Test strategy outline

The new test file binds each rule to one failing fixture. `dev/bin/check-catalog` on the unchanged repo must fail with exactly the two description lines before the identity text changes. Then `dev/bin/release-checks`, `dev/tests/lint-skills.test.sh` and `shellcheck` pass.

## Review log

- non-blocker: rule 4 passes when no command holds `${CLAUDE_PLUGIN_ROOT}` (empty hooks object, brace-less variable).
- non-blocker: "never a traceback" has no test for a missing README or manifest, a manifest without `plugins`, or a missing description; a missing `skills/` has no message.
- non-blocker: other lists of what the gate runs go stale: `README.md:72-77`, the step name in `.github/workflows/lint.yml`, the "no hooks/" comment in `dev/tests/lint-skills.test.sh`.
- non-blocker: `docs/invariants.md` status stamp names an older commit; its column names are "Enforced by" and "Gap and its PRD".
- non-blocker: invariant 7 - the `.claude-plugin/` commit waits for the attended release (accepted gap, row 7 of `docs/invariants.md`).
- question: should the CHANGELOG name the new gate check? The PRD lists only the description and README entries.
- question: the missing-`python3` sentence comes from audit finding M15; the Windows effect is unverified.
dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 5, question 2
- non-blocker: an empty marketplace `plugins` list passes rule 3.
- non-blocker: rule 4 treats a `--opt=${CLAUDE_PLUGIN_ROOT}/x` argument as a script path.
- non-blocker: rule 3 is a substring match, so `postminimalism` would pass.
- question: the dot-directory exemption under `skills/` is not stated in the PRD.
- blocker fixed: a table row without a backticked name bypassed rules 1 and 2.
dispatch 2 (codex): cardinal-sin 0, blocker 1, non-blocker 3, question 1
- blocker: a row without a leading pipe still bypassed rules 1 and 2.
dispatch 3 (codex): cardinal-sin 0, blocker 1, non-blocker 0, question 0
- run 1 result: failed (blocker open after dispatch 3). The row rule was rewritten; run 2 follows.
- non-blocker: an unbalanced double quote in a row shifts the phrase pairs, so a wrong phrase can pass rule 2; report an odd quote count.
- non-blocker: rule 1 does not say that the outside-the-block test and the blank-line test use the stripped line; they do.
- non-blocker: a second table without leading pipes in the same section is not checked.
- non-blocker: Risks says a renamed heading reports every skill; rule 1 gives one "no skill table" message.
- non-blocker: curly quotes skip rule 2.
dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 5, question 0
- blocker fixed: a YAML comment on the description line could satisfy a phrase.
- non-blocker: `shlex.split` keeps a trailing `;` on a path token in a compound hook command.
- non-blocker fixed: the test list expected a valid pipe-free row to fail.
- question: the scratch manifests of `lint-skills.test.sh` are copies of the real ones, so they hold the word once the identity text lands.
dispatch 2 (codex): cardinal-sin 0, blocker 1, non-blocker 2, question 1
- reported as blocker: a quoted description with a trailing comment could still satisfy a phrase.
dispatch 3 (codex): cardinal-sin 0, blocker 1, non-blocker 0, question 0
- adjudication (coordinator, 2026-12-24): rated non-blocker, since all 14 skill descriptions are unquoted. Closed anyway by rejecting a quoted description; this last edit had no further reviewer pass.
