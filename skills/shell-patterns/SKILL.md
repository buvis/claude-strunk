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
