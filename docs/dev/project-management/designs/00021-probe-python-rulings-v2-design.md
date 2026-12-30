# Probe Python rulings outside the compat table, 00021 v2

## Architecture fit

The release gate already runs `dev/tests/rulings.test.sh`. Bind the behavior to the published sentence there. The compat verifier remains responsible for interpreter versions. No hook, CI, release or public CLI change.

## Module placement

- Edit `dev/tests/rulings.test.sh` around the existing web and shell sections. Add `dev/tests/ruling_probes.py`.
- Correct disproved facts only in `skills/{python-testing,python-patterns}/SKILL.md` together with their probes and `CHANGELOG.md` Fixed entries. Put the date of historical evidence at each skill's end.
- Record line dispositions, versions, failures and mutation evidence in `docs/dev/project-management/reviews/00021-probe-python-rulings-v2-build.md`. Leave the PRD and old design alone.

## Interfaces & contracts

1. Keep the no-argument script, counters, skips, final nonzero on any failure and existing assertions. Resolve root with CDPATH cleared. In Bash 3.2, `check_ruling FILE LINE [LINE ...]` receives literal complete lines including indentation. Require `rg -F -x -q -- "$line" "$file"` per line. For a block, also require the literal newline-joined lines between newline boundaries in the file padded with newlines. Reject a missing, edited, split or reordered block with `ruling text changed: update the probe or the ruling` and location. Use quoted here-docs or ANSI-C quotes. No evaluation of skill text.
2. Run `uv run --no-project --with pytest --with pytest-asyncio` with additional unpinned tools as needed (pytest-cov, ruff, python-dotenv, bandit) from a fresh temporary directory. Invoke the absolute helper via Python isolated mode. Pass no repo cwd or project config into probes. Python owns behavioral checks, Bash owns text. Print each probe name on success and a named assertion or exception on failure. A failed child or missing dependency must fail the script. Keep the whole warm run below 60 seconds.
3. Start with the unregistered marker control. Run pytest in fresh subprocesses with isolated files under the temporary directory, using the same interpreter. Check exit, warning type, typo name and failure reason. Preserve the negative stale async wording check. Cover testing lines 13,14,16,19-22,25-26,29-32,35-36. Use two real imported namespaces for patching, wrong arity, called before awaited, observable teardown after exit, fixture scope and autouse side effects, distinct Path directories and configured cleanup, actual collected IDs and -k selection, registered vs misspelled marks, missing coverage lines, and config-dependent behavior. Prove strict by default without config, auto via config and override with an assertion sentinel. Exercise both fixture decorators with marked consumers and distinguish fixture-specific rejection from unrelated errors.
4. Cover patterns rows 14-19, 23, 28-31, 33-34, 36-37, 39, 42, 46, 50-52. Check evaluated union annotations, structural protocol, frozen and mutable records, explicit/implicit/suppressed chains, metadata and signature with and without wraps, Path composition, import syntax and dynamic import, shared versus fresh defaults, slots, mangling including subclass and attribute access, identity versus overloaded equality, subclass checks, tool commands and environment behavior. Guard adjacent code lines that form a ruling as one block. Use real local files and synthetic values, no user secrets. Check the original Ruff sorting assertion in isolation. Reproduce F-only failure and test `ruff check --extend-select I --fix` with the same fresh unsorted input under both configurations. Require successful exit and sorted source. Preserve formatter and linter checks. Correct line 46 and the existing changelog claim at line 34.
5. For each of the five quick rows (36-40), require the exact whole quick row and its corresponding full reference row (21,24,32,93,92 respectively) in their own sections. Scope by exact level-two version and level-three syntax/removal heading in Bash. Match the complete row and fix on each side despite different examples. Reject changes to a heading, version, subject or fix. Use the same diagnostic.
6. Each ruling line in the two skills gets a separate numbered disposition, `probed` or `taste, no probe`, with tested clauses and reason. Check historical clauses against linked sources. Append `<!-- facts checked: YYYY-MM-DD -->` with actual verification date. Report the exact old line and a failing observation before any wording change. Keep fixes on this feature branch. No release.

## Data flow

The shell creates and removes scratch files. It checks text independently, runs the Python checks, and propagates errors via the existing failure counter. The helper uses fresh child directories for incompatible pytest modes and tool configurations. No files go in the caller's directory.

## Reuse inventory

- `dev/tests/rulings.test.sh` supplies check, fail_test, skip_test, temporary directory and existing control inputs.
- `dev/bin/release-checks` shows safe root resolution. `dev/bin/lint-skills:check_facts_stamp` checks the date format and age.
- `dev/bin/verify_compat_probes.py` groups rows by section. Its interpreter checks do not compare prose. Reuse the grouping idea in Bash.
- No exact block helper found. Searched dev for check, validate, verify, match, resolve and lookup with line, block, row, contiguous and rg -F -x.

## Alternatives considered

- Smallest diff, inline more shell snippets and substrings. This misses appended contradictions and duplicates pytest setup.
- Selected a shell text guard and one Python helper. It keeps existing callers and runs child pytest processes in one uv environment.
- A Markdown parser and new manifest would introduce another inventory for five rows. Fixed pairs and scoped headings cover the current contract.

## Risks & edge cases

- Tool defaults may change. Use unpinned packages and pair negative cases with positive controls. Keep the historical [Python 3.10](https://docs.python.org/3/whatsnew/3.10.html#pep-604-new-type-union-operator) and [pytest 8.3.5](https://github.com/pytest-dev/pytest/blob/8.3.5/src/_pytest/python.py) to [8.4.0](https://github.com/pytest-dev/pytest/blob/8.4.0/src/_pytest/python.py) evidence separate from runtime results.
- New rows need another pair. A shell ruling change must retain the skip paths. Future Python clauses need both guards and behavioral coverage.
- Preflight on 2026-12-29 confirmed that importlib can load my-script.py and regular import syntax fails. Scope the wording to the syntax. Limit slots to a simple class with no inherited instance dictionary. Reproduce any counterexamples before editing.

## Test strategy outline

Recheck file absence and baseline before migration. Use disposable copies for prefix, suffix, middle edit, reversed and split slots, and a changed quick version. Require nonzero and the exact message each time. Invert three behavioral expectations separately in copies. Record their failure lines. Run from outside the checkout, time a warm run, run ShellCheck and the release gate. Stop on premise drift.

## Review log

dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 7, question 3

- Concerns in contract 1-2: distinguish rg errors from absent lines, isolate host settings, bound children, and keep behavioral names aligned with text.
- Concerns in contract 4-5: unused imports could disappear, independent literals may encode inconsistent versions, and the scoped row lookup has no named interface.
- Questions in contract 1-6: which dependencies can skip, which original Ruff assertion stays, and where to report historical evidence.

dispatch 2: codex unavailable, Claude fallback

dispatch 2 (claude-fallback): cardinal-sin 0, blocker 0, non-blocker 8, question 2

- Concerns in contract 1-2 and 6: link names, detect new lines, retain guard tests, interpreter choice and failure aggregation.
- Concerns in contract 3 and 5: exact ID types and config control, plain fixture diagnostics across versions, and how to fix an incorrect quick row.
- Questions in contract 1 and 6: missing uv and existing stamps.

Both reviews used native Claude CLI, claude-opus-5-6 at high effort, no tools. Sessions d0fe3b57-3cc3-4c37-94f4-d292f605d456 and 0fa88acc-e63c-4727-82fb-64b5a877b872. The Codex helper refused nesting (exit 3). Neither review found a blocker.
