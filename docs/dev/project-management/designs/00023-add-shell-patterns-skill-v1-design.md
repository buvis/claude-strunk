# Design: shell-patterns skill (PRD 00023)

## Architecture fit

One new product file under `skills/`, probes in the existing `dev/tests/rulings.test.sh`, and catalog text. No change to `hooks/`. `dev/bin/check-catalog` (in `dev/bin/release-checks`) already requires a README row per skill. The probe helper of PRD 00021 is absent (parked), so probes use the file's `check` helpers.

## Module placement

- New: `skills/shell-patterns/SKILL.md`.
- Edit: `dev/tests/rulings.test.sh` (probe block before the summary line; header comment; summary line).
- Edit: `README.md` (one table row), `CHANGELOG.md` ("Added" under `[Unreleased]`).
- Edit: `AGENTS.md` Goal item 1: replace "(shell is planned: PRD 00023)" and name shell beside Python, Rust and the web, because the old words become false with this commit.

## Interfaces & contracts

### `skills/shell-patterns/SKILL.md` (verbatim)

````markdown
---
name: shell-patterns
description: Use when writing, reviewing, or fixing shell scripts - pipefail traps, temp files, quoting, macOS bash 3.2. Triggers on .sh/.bash file edits, "bash", "shell script", "shellcheck", "set -e".
---

# Shell Patterns

Pick a side. These are the rulings, not a tutorial.

## Core opinions

| Rule | Why |
|------|-----|
| Start with `#!/usr/bin/env bash` and `set -euo pipefail` | Stops on most unhandled failures, not all: `-e` is off in `if`, `while`, `&&`, `\|\|` and `!` tests, and by default inside `$(...)`. |
| Declare first, then assign: `local name; name=$(command)` | `local name=$(command)` hides the exit status of the command. |
| `tmp_dir=$(mktemp -d)`, then `trap 'rm -rf -- "$tmp_dir"' EXIT` | A fixed name under the temporary directory collides with other runs and can be planted. Keep `tmp_dir` global: the trap runs after a function's locals are gone. |
| `printf '%s\n' "$data"`, not `echo` | `echo` eats data such as `-n` or `-e`, and some shells make it rewrite a backslash. |
| `LC_ALL=C sort` when the order is compared or stored | The order of `sort` depends on the locale. |
| Run `shellcheck` in CI and fix each warning in the script | A warning that stays hides the next one. |

## Traps

- Under `pipefail`, a pipe into `head` or `grep -q` can kill the writer with exit 141, because the reader leaves early. For the first line of output that ends, use `line=$(command | sed -n 1p)`, which takes the whole stream. `IFS= read -r line < <(command)` returns 1 on empty output and hides the status of the command.
- `grep -c` and `grep -q` exit 1 on no match, which ends a script under `set -e`. Where "no match" is a valid result, write `count=$(grep -c pattern file) || [ $? -eq 1 ]`, which still fails on a read error (exit 2). Use `|| true` only where every failure is harmless. For `grep -q`, `|| true` throws the answer away: write `rc=0; grep -q pattern file || rc=$?; [ "$rc" -le 1 ] || exit "$rc"`, then test `$rc` (0 match, 1 none), because a plain `if` takes a read error as "no match".
- Go to the script's own directory with `CDPATH='' cd -- "$(dirname -- "${0}")"`, because an inherited `CDPATH` sends a relative `cd` elsewhere.
- Quote each expansion and build argument lists in arrays, passed as `"${args[@]}"`, so a space does not split a word. If the array can be empty, pass `${args[@]+"${args[@]}"}`: bash 3.2 under `set -u` fails on the plain form.
- macOS ships bash 3.2: no `mapfile`, no associative arrays, no `${var,,}`. Use them only in a script that states "needs bash 4" and checks the version, or it breaks on a stock Mac.
````

### Probes in `dev/tests/rulings.test.sh`

Variable `shell_skill="$repo_root/skills/shell-patterns/SKILL.md"`. All snippets run in `$tmp_dir/shell` with `bash -c` (the PATH bash), except ruling 8 and the empty-array probe, which use `/bin/bash`. The fact checks come first and do not read the skill; each ruling then has one `check "..." rg -F -q -- "<phrase>" "$shell_skill"`.

| Ruling | Fact check(s), expected | rg -F phrase |
|---|---|---|
| 2 | `set -o pipefail; seq 1 100000 \| head -n 1` exits 141; the same into `sed -n 1p` exits 0; `seq 1 100000 \| grep -q 1` exits 141; `read -r l < <(true)` returns non-zero | `kill the writer with exit 141` |
| 3 | on a file with no match, `grep -c` exits 1 and `grep -q` exits 1; `grep -q` on a missing file exits 2; under `set -e`, `count=$(grep -c zz f) \|\| [ $? -eq 1 ]` continues with count 0, and the same on a missing file exits non-zero; the `rc=0; grep -q ... \|\| rc=$?; [ "$rc" -le 1 ] \|\| exit "$rc"` remedy under `set -e` leaves `rc` 0 on a match, 1 on none, and exits 2 on a missing file | `exit 1 on no match` |
| 4 | in a function, `local v=$(false)` leaves `$?` 0; `local v; v=$(false)` leaves 1 | `hides the exit status of the command` |
| 6 | with `./sub` and `other/sub` both present, `CDPATH=<dir>/other bash -c 'cd sub >/dev/null && pwd'` ends in `/other/sub`; with `CDPATH=''` prefixed to `cd` it ends in `shell/sub` | `CDPATH='' cd --` |
| 7 | `printf 'a\nB\n' \| LC_ALL=C sort` prints `B` then `a`; if `locale -a` lists en_US.utf8 or en_US.UTF-8 and the same input under it prints a different order, count one pass for "the locale changes the order", else one skip (never a failure) | `LC_ALL=C sort` |
| 8 (3.x only) | under `/bin/bash`, `mapfile x </dev/null`, `declare -A m` and `v=A; echo "${v,,}"` each exit non-zero | `macOS ships bash 3.2` |
| 9 (3.x only) | under `/bin/bash`, `set -u; a=(); printf '%s' "${a[@]}"` exits non-zero; `set -u; a=(); set -- ${a[@]+"${a[@]}"}; echo $#` prints 0 | `bash 3.2 under` |
| 10 | `x=-n; echo "$x"` prints nothing; `printf '%s\n' "$x"` prints `-n`; after `shopt -s xpg_echo`, `echo 'a\tb'` differs from `printf '%s\n' 'a\tb'` | `printf '%s\n'` |
| 1 | `set -e; f() { false; echo on; }; if f; then :; fi` prints `on`; `set -e; x=$(false; printf ok); echo "$x"` prints `ok` | `by default inside` |
| 5 | `bash -c` that makes the directory, sets the trap and prints the path: the path is gone afterwards | `tmp_dir=$(mktemp -d)` |

The text checks for rulings 8 and 9 run on every host; only their fact checks are skipped.

Skip accounting: a counter `skip=0` and `skip_test() { skip=$((skip + 1)); echo "skipped: $1"; }`. When `/bin/bash --version` does not report `version 3.`, call `skip_test "no bash 3.2 (ruling 8)"` and `skip_test "no bash 3.2 (ruling 9)"`. Summary line: `rulings.test.sh: $pass passed, $fail failed, $skip skipped`. Exit stays `[ "$fail" -eq 0 ]`.

The probes themselves obey the rulings: `set -euo pipefail` stays on, so capture an expected non-zero status with `status=0; cmd || status=$?`. For the 141 case run the pipeline inside its own `bash -c`.

### README row (verbatim, after the `rust-testing` row)

`| `shell-patterns` | Editing `.sh`/`.bash`; "bash", "shell script", "shellcheck", "set -e" |`

### CHANGELOG (under `[Unreleased]`, `### Added`)

`- **shell-patterns**: new skill with rulings for shell scripts (pipefail traps, temporary files, quoting, bash 3.2 on macOS)`

Notes on the probes:

- `${0}`, not `$0`, in the skill: Claude Code replaces `$0` and `$1` in a skill body with invocation arguments. This deviates from the literal PRD text of ruling 6 for that reason. Add one check: the skill holds no `$` followed by a digit and no `$ARGUMENTS` (a regex `rg` call whose exit status must be exactly 1, so a missing file fails; not `rg_absent`).
- Pass rg phrases that hold backticks or `$` in single quotes. No shellcheck suppression comment.
- Ruling 7: capture `locale -a` in a variable first, then match, and use the name that matched.
- The 141 probes need SIGPIPE at its default. Run those pipelines through `python3 -I` with `subprocess.run(["bash","-c",...])`, which restores SIGPIPE in the child, and end with `sys.exit(subprocess.run(..., timeout=30).returncode)`.
- Ruling 11 is practice, not a tool fact, and has no probe.
- Probes, skill, README, CHANGELOG and AGENTS.md go in one commit, so master never holds a failing gate. No push and no release from the loop. A local commit is not live (invariant 7 protects what users install), and this batch commits skill changes this way; the attended release is reported as open.

## Data flow

The plugin loader reads the frontmatter description; a matching edit or phrase loads the body. The gate runs the probes and the catalog check. Nothing runs at session start.

## Reuse inventory

- `dev/tests/rulings.test.sh`: `check`, `contains`, `fail_test`, `tmp_dir` with its EXIT trap, `repo_root`. Use them.
- `skills/rust-patterns/SKILL.md`: house style (frontmatter, lead line "Pick a side.", `## Core opinions` table). Copy it.
- `dev/bin/lint-skills`, `dev/bin/check-catalog`: structural and catalog checks; no change.
- `rg -n -i "pipefail|shellcheck" skills`: no existing shell rulings to move.

## Alternatives considered

1. Smallest diff: the skill file and README row with no probes. Rejected: invariant 1 (a fact has a check).
2. Chosen: skill plus probes in the existing test file.
3. A separate `dev/tests/shell-rulings.test.sh`. Rejected: the PRD names the existing file, and a new one needs edits to the gate and the CI shellcheck list.

Ruling 3 cannot sit in the table because `|| true` holds pipe characters, so the traps are a list.

## Risks & edge cases

- CI runs on ubuntu: the 3.2 fact checks skip there; they run on the owner's Mac, where releases are made.
- en_US locale may be absent in a container: counted as skipped.
- The empty-array guard is a clause of ruling 9, not a twelfth ruling: without it rulings 1, 8 and 9 together produce a script that fails on macOS.
- Likely next changes: more shell rulings (add rows), PRD 00024 trimming. Nothing here boxes them in.
- Outside the repo: the owner's delivery hook does not name the new skill. Follow-up, not in scope.
- The success criterion on the repo's own scripts is a report only: list each break of the eleven rulings in `dev/bin` and `dev/tests` with its line, and fix none, except that the new probe code must break none.

## Test strategy outline

- Phase 0: add probes, run; fact checks pass, text checks fail (skill absent).
- Phase 1: add skill and docs; `dev/tests/rulings.test.sh` and `dev/bin/release-checks` exit 0.
- Invert the expected result of each of the six PRD probes (2, 3, 4, 6, 7, 10) once, record the failure line, revert.
- `shellcheck dev/tests/rulings.test.sh` exits 0.

## Review log

- dispatch 1 non-blockers, fixed in the doc because a wrong ruling is the worst defect here: grep -q remedy, grep -q pipe case, echo reason, set -e reason, SIGPIPE, phase commits, locale detection, unprobed rulings.
- follow-up outside scope: skills/rust-patterns/SKILL.md holds `$1`, which Claude Code can replace with an invocation argument.
dispatch 1 (claude): cardinal-sin 0, blocker 2, non-blocker 7, question 2
- dispatch 2 first codex call could not read files in its sandbox; re-run with the documents inlined.
- dispatch 2 open non-blockers: finite `seq` in the 141 probe could finish early (100000 lines exceed the pipe buffer); `read` also returns non-zero on an unterminated last line; add a failing-producer `read` probe; run the full ruling 6 expression with a spaced script name; test the array guard with populated arrays on both bashes; positive controls for the ruling 8 probes. The implementer should take these where cheap.
- dispatch 2 blocker "commit conflicts with invariant 7": rejected, see the commit note.
dispatch 2 (codex): cardinal-sin 1, blocker 5, non-blocker 6, question 1
dispatch 3 (codex): cardinal-sin 0, blocker 1, non-blocker 0, question 0
- first design run failed on that blocker (grep -q hid read errors); fixed, and one re-run of the review follows (loop-mode retry).
- re-run non-blockers: local tmp_dir plus EXIT trap, and the `$`-digit check (both fixed); `grep -c` remedy on a pipe accepts a writer that exits 1 (open).
dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 3, question 0
dispatch 2 (codex): cardinal-sin 0, blocker 0, non-blocker 0, question 0
