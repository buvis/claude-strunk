# Lines of this repo's scripts that break a shell-patterns ruling

PRD 00023, third success criterion. Read at commit 75ff9c2 by a search for each ruling plus a reading of `dev/bin`; the PRD excludes the fixes. Numbers are the PRD's ruling numbers. Rulings 1, 4, 7 and 8: no break found.

| Ruling | Lines | Break |
|---|---|---|
| 2 | dev/bin/lint-skills:71 | `read` with a trailing true hides a failure of `find` or `sort` |
| 3 | dev/bin/lint-skills:221, 249; dev/bin/verify-compat:53, 54 | the or-true form also hides a read error of the file |
| 5 | dev/bin/verify-compat:46 | `mktemp` with no `-d` |
| 5 | dev/tests/verify-compat-probes.test.sh:234 | a temporary directory with no EXIT trap; an early exit leaves it |
| 5 | dev/bin/verify-compat:47; dev/tests/check-catalog.test.sh:11; hooks.test.sh:16; lint-skills.test.sh:15; rulings.test.sh:11; verify-compat-table-crosscheck.test.sh:14 | an EXIT trap with no `finished` flag: on bash 3.2 an unbound variable can give exit 0 |
| 6 | dev/bin/release:7; dev/tests/check-catalog.test.sh:7; hooks.test.sh:12; lint-skills.test.sh:10; rulings.test.sh:7; verify-compat-probes.test.sh:22; verify-compat-table-crosscheck.test.sh:9 | a relative `cd` with no empty `CDPATH` |
| 9 | dev/bin/lint-skills:150 | an empty array passes one empty argument (`:-`), not none |
| 10 | dev/bin/lint-skills:11, 44, 48, 52, 88, 106, 110, 116, 121, 152, 183, 205, 236, 254, 283, 289, 292, 295, 305, 316, 321, 327, 341; dev/bin/verify-compat:21; dev/bin/release:12; dev/bin/release-checks:13, 20, 25 | `echo` prints a path, a file's text or a caller's value |
| 10 | dev/tests/check-catalog.test.sh:18; hooks.test.sh:23; lint-skills.test.sh:22; rulings.test.sh:19, 24; verify-compat-probes.test.sh:30, 290; verify-compat-table-crosscheck.test.sh:21 | `echo` prints a message that a caller builds |
| 11 | dev/bin/lint-skills:163, 220, 248 | a suppression comment in place of a fix |

Not listed: `echo` of fixed text or a number, the or-true form after a `grep` that reads a pipe, and the snippets of `rulings.test.sh` that break a ruling on purpose.

What closes it: a PRD that fixes the ruling 5 and ruling 6 lines first, because those can change a result. The ruling 10 lines have a text in front of the value, so they fail only on a shell whose `echo` rewrites a backslash.
