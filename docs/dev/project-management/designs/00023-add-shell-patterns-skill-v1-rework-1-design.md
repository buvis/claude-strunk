# Rework design, cycle 1: shell-patterns skill (PRD 00023)
Source review: docs/dev/project-management/reviews/00023-add-shell-patterns-skill-v1-review-1.md (head_sha d6a235f02aa208aab0bfb182af6dcabdde48de89)

## Architecture fit

Prior fix: none - there was no prior rework fix.

The one CRITICAL is in test code: the ruling 5 probe block of `dev/tests/rulings.test.sh`, added by commit b3596a3. `dev/bin/release-checks` runs that file on a developer machine and in CI. The fixture `trap-local.sh` deletes `$local_dir` from an EXIT trap after the function's `local` is gone. When the caller exports `local_dir`, the trap finds the caller's value and deletes that path. This was reproduced with an empty scratch directory.

## Module placement

- Edit: `dev/tests/rulings.test.sh`, the ruling 5 block only (the `trap-local.sh` fixture and its checks, lines 185-200 at head_sha).
- No new file. No change to `skills/shell-patterns/SKILL.md` for this finding: the ruling "Keep `tmp_dir` global" is correct.

## Interfaces & contracts

Closes: R4 🔴 The EXIT trap can delete an unrelated directory when the caller exports `local_dir`. After the function returns, Bash restores the inherited value. Unset `local_dir` before calling `make_dir` and confine the fixture to the test directory. (dev/tests/rulings.test.sh:190)

Confinement is met because the new fixture creates and deletes no directory.

Replace the whole `trap-local.sh` part of the ruling 5 block, from the line `cat >trap-local.sh <<'EOF'` through the line `rm -rf -- "$left_dir"`, with exactly:

```bash
# The trap only prints: without the unset it sees the caller's local_dir, and
# that value must never reach a delete.
cat >trap-local.sh <<'EOF'
set -euo pipefail
unset local_dir
set_trap() {
  local local_dir=inside
  trap 'printf "%s\n" "$local_dir"' EXIT
}
set_trap
EOF
status=0
trap_out=$(local_dir=inherited bash trap-local.sh 2>trap-error) || status=$?
check "an EXIT trap that names a function's local fails under set -u once the function returns" [ "$status" -ne 0 ]
check "that trap finds the local unbound" contains "$(<trap-error)" "local_dir: unbound variable"
check "the fixture unsets an inherited local_dir before its trap runs" [ -z "$trap_out" ]
```

Rules:

- The fixture holds no `rm`, no `rmdir` and no `mktemp`. The variables `left_dir` and the check "that trap leaves the directory behind" are removed.
- `make-tmp.sh` and its two checks do not change: it assigns the global `tmp_dir` before it sets the trap, so an inherited value cannot reach the delete.
- No shellcheck suppression comment. `shellcheck dev/tests/rulings.test.sh` exits 0.

## Data flow

The test writes the fixture into `$tmp_dir/shell` and runs it with `local_dir=inherited` in its environment. The fixture unsets the variable, sets the trap in a function and ends. The trap runs, finds no `local_dir`, and bash ends with a non-zero status and "unbound variable" on stderr. The test compares status, stderr and stdout. No path is deleted.

## Reuse inventory

- `dev/tests/rulings.test.sh`: `check` and `contains`. Use them. The `status=0; cmd || status=$?` pattern of the same file captures the status.
- `rg -n "rm -rf|trap " dev hooks skills`: every other delete in the repo names a variable that the same script assigned at global scope. No second site has this defect.

## Alternatives considered

1. Smallest diff: add `unset local_dir` to the present fixture and keep its delete. Rejected: safety then hangs on one line, and a later edit that drops it brings the data loss back.
2. Chosen: a trap that prints. The fact under test is "once the function has returned, the local is gone when the trap runs", which needs no directory. The block cannot delete anything.
3. Remove the probe. Rejected: the skill states the fact, and invariant 1 of AGENTS.md wants a check for it.

## Risks & edge cases

- Measured on `/bin/bash` 3.2 and the PATH bash, with and without an exported `local_dir`: exit 1, empty stdout, "local_dir: unbound variable" on stderr. Control with a global variable: exit 0 and the value on stdout, so the probe can fail.
- The lost check "leaves the directory behind" is a direct result of the unbound variable and needs no probe of its own.
- Rollback: revert the rework commit. No stored state changes.
- The other findings of the cycle (the exit status under an EXIT trap on bash 3.2, the ruling 7 probe, the `read` text, the line list) are fixed by their own tasks from their verbatim text. Most touch other lines of this file or of the skill file, so the tasks run one after the other.
- Likely next changes: more probes in this file, and PRD 00021's helper. Neither is limited by this block.

## Test strategy outline

- Run `dev/tests/rulings.test.sh`: exit 0, no FAIL line.
- Fail-first, without a real delete: remove `unset local_dir` from the fixture. The three ruling 5 trap checks fail, because the trap prints `inherited`. Restore the line.
- Run `shellcheck dev/tests/rulings.test.sh` and `dev/bin/release-checks`: exit 0.

## Review log

- dispatch 1, fixed in the doc: the third check's name stated the opposite of the real fact; the `Closes:` text lacked the remedy sentence; the fact holds only after the function returns.
- dispatch 1 open non-blocker: `skills/shell-patterns/SKILL.md:16` says "the trap runs after a function's locals are gone". Measured: `exit` inside the function still sees the local (both bashes), and so does a `set -e` failure on bash 3.2. "can run after" is exact. The task for review row R5 edits that row.
- dispatch 1 was re-run once (minimum-engagement check); the counts below cover both passes.
dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 2, question 1
- dispatch 2 open non-blockers: the three checks stay green when `local local_dir=inside` is deleted (they still fail when `local` becomes a global); no text check binds "Keep `tmp_dir` global" (the task for R5 can add one); a plain revert brings the unsafe delete back, so a rollback must keep the print-only trap.
dispatch 2 (codex): cardinal-sin 0, blocker 0, non-blocker 3, question 0
result: ok

