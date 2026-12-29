# PRD 00023 v2 build checks

## Direct build evidence (2026-12-29)

Line 24 still matched v1 at 9567ff0. On PATH Bash 5.3.20 and /bin/bash 3.2.57, v1 returned 0 instead of 1 for both `! true` and `false && true`. The print-only replacement for deletion selected the inherited directory `docs/dev/tmp/tmpeqnwd459/caller storage` in all four cases. The sentinel survived. All scratch copies were discarded.

Before the edit, five text checks failed on v1. The final suite rejected v1 on six checks after the ownership check was added. The print-only replay failed these checks on both shells (PATH labels shown):

```text
FAIL: bash exits 1 for negation
FAIL: bash exits 1 for and-list
FAIL: bash leaves inherited storage alone for normal
```

Separate scratch runs removed the array warning, removed the local declaration, then inverted the ruling 2 head and endless-read expectations. Each produced one failure:

```text
FAIL: shell-patterns states the empty array trap
FAIL: the function sees its local value
FAIL: under pipefail a pipe into head exits 141
FAIL: the read remedy stops on endless output
```

The corrected skill has 28 lines. With `nope` exported and an inherited directory, ShellCheck and the release gate exited 0. Both shells preserved the sentinel and printed the owned path once. The Bash 3.2 control ran. Rulings: 137 passed, 0 failed, 0 skipped. Hooks: 19 passed. Compatibility: 43 assertions on each of five interpreters, 0 failures.

## Secondary verification (2026-12-29)

The coordinator confirmed that line 24 at 9feb4a8 matched 9567ff0. It put `finished=1` last and deleted `"$tmp_dir"` in the EXIT trap. I replaced only the deletion with `printf` in a scratch script. PATH Bash 5.3.20 and /bin/bash 3.2.57 each returned 0 instead of 1 for both `! true` and `false && true`. All four runs printed the inherited directory `docs/dev/tmp/tmp2r4q431p/caller storage`. Its `sentinel` file stayed intact. I confirmed the scratch directory was gone after the replay.
