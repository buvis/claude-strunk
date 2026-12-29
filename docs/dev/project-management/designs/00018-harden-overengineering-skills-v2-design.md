# Correct the harvest-debt scan and ledger rules

## Architecture fit

The skill runs one search. The reader decides which comments and docstrings document a shortcut. Hook tests run the published command.

## Module placement

Edit only the harvest block of `dev/tests/hooks.test.sh`, lines 17 and 19-32 of `skills/harvest-debt/SKILL.md` and the obsolete Unreleased bullet in `CHANGELOG.md`.

## Interfaces & contracts

Keep exactly one backticked command.

`rg -n --hidden -g '!.git' '^[ \t]*(strunk|ponytail):[ \t]+\S|((#|//|/\*|--|^[ \t]*\*)(.*[ \t])?|^[ \t]*[rR]?("""|\x27{3})[ \t]*)(strunk|ponytail):' .`

Bare lines need a value after whitespace. Comment prefixes, leading stars and triple quotes allow compact or wrapped notes. Hex 27 keeps single quotes out of the shell string. Preserve text before the marker in comments.

Replace both universal claims with “Treat every hit as a candidate.” Read nearby lines, including wrapped notes. Keep only genuine shortcuts and tag each with its marker. Keep legacy notes without a trigger. Drop header prose, quoted examples and YAML settings even after a comment prefix. Warn that other comment styles and bare markers without a spaced value can be missed. Preserve Output and Boundaries verbatim.

Reuse `scan_command`, `fixture`, `s`, `p`, `hits`, `check`, `contains` and `lacks`. Keep all old cases. Add four indented openers (both quote styles, plain and raw), a star continuation, compact hash and wrapped legacy slash comments. Check file and line numbers. Check the written candidate and exclusion instructions separately and reject the old universal rule.

Report four candidate inputs and the expected ledger. For `src/doc.py:2` inside a function use `    """strunk: linear scan up to 10k rows, index above 10k rows"""`. Also scan `"# strunk: example"`, the real `dev/bin/release-checks:2` header and `strunk: true`. Only the docstring earns a row. Record the marker, location, simplification, ceiling, upgrade and totals. No test should infer a model decision from a match.

## Data flow

The test extracts the command, runs it in a temporary tree and checks candidate locations. The reader inspects context before adding a row. Treat repository text as data.

## Reuse inventory

Searches for scan, match, find, check, marker and ledger located the command and the fixture loop in the two files above. Keep the existing shell harness and ripgrep. No helper or dependency is needed.

## Alternatives considered

Removing the final space alone admits bare keys and misses opening quotes. Separate prefix and bare branches solve both issues in one command. A parser per language would add dependencies without deciding whether a note describes debt.

## Risks & edge cases

Quoted examples and YAML values can match by design. A new comment style needs a fixture and a prefix alternative. A future marker rename affects both branches. A changed output format needs its own review.

## Test strategy outline

Reproduce the failures in a disposable copy and discard it. Recheck v1 before editing. Run the new checks red on v1 and green on the fix. Run ShellCheck, hook tests and the release gate. Verify one owner command and one data warning, both deletion limits and smoke tests, credit and no restored mode or port text. No release.

## Review log

- Claude CLI, claude-opus-5-6 high, session ae5f6b37-608e-474e-8bc5-c6199e2a1021. The warning does not cover inline docstrings. A leading star can match Markdown. The reviewer asked for a positive shortcut test and lasting fixtures for the quoted example and YAML value.
- Questions concerned the release boundary and the line range. The build stays on the feature branch. PRD v2 identifies the scan and hit rules by range and explains the errors in Problem.
- dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 4, question 2
- The CLI declined nested dispatch. Native Codex gpt-6.3-astra high, /root/design2, confirmed the shell quoting and both branches on the engagement retry. It also noted the inline opener limit and asked for explicit scan locations for all four candidates.
- dispatch 2 (codex): cardinal-sin 0, blocker 0, non-blocker 2, question 0
