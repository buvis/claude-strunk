# PRD 00018 v2 build evidence

## Task 1. Reproduce v1

The shipped skill matched 9567ff0. The original 19 checks passed. In a disposable copy, 19 passed and 11 failed (exit 1). The seven missing locations were as follows. The table shows the content of each target line.

| Location | Input |
| --- | --- |
| src/doc.py:2 | `    """strunk: linear scan up to 10k rows, index above 10k rows"""` |
| src/single.py:1 | `    '''ponytail: fixed limit'''` |
| src/raw_double.py:1 | `    r"""ponytail: fixed limit"""` |
| src/raw_single.py:1 | `    R'''strunk: fixed limit'''` |
| src/star.c:2 | ` * strunk: linear scan` between `/*` and `*/` |
| src/compact.py:1 | `# strunk:linear scan` |
| src/wrapped.js:1 | `// ponytail:` followed by `// linear scan` |

The four text checks failed because v1 had no general candidate or exclusion rule and still said “Each hit is one ledger row” and “always real debt”. The scratch copy was discarded. Task 2 started with the same command and claims.

## Task 2. Expected ledger

Read these four inputs together. The scan should find all four. This table records the expected judgment separately.

| Input | Decision |
| --- | --- |
| The docstring in `def lookup():` at src/doc.py:2 above | Keep the stated limit and upgrade. |
| `"# strunk: example"` | Drop the quoted example. |
| `# Pre-release checks for strunk: the manifests parse and agree on the version,` at dev/bin/release-checks:2 | Drop the header. |
| `strunk: true` | Drop the YAML setting. |

Expected ledger for marker `strunk`

```text
src/doc.py:2 — linear scan. ceiling: 10k rows. upgrade: index above 10k rows.
1 markers, 0 with no trigger.
```

## Verification

- Before editing the skill, the worktree repeated the same 11 failures. An adversarial run showed a scan that returned only the first match per file could pass. The strengthened test puts both wrapped markers in `src/db/index/wrapped.rs` on lines 1 and 3. It also checks original line text, ignored files and unrelated labels.
- On v1 the final tests gave 26 passed and 12 failed (8 missed positions and 4 text checks). The four-input scan returned the three false positives only. After the fix all four matched. The one expected row above comes from reading their context.
- On the staged patch `dev/bin/release-checks` exited 0. Hook tests passed 38/38 and rulings passed 90/90 with no skips. All 43 compatibility assertions passed on five interpreters. Lint and catalog checks found no violations in 15 skills.
- The other CI scripts passed 136 catalog, 126 skill lint, 22 probe and 6 cross-check tests. ShellCheck and `git diff --check` passed. A separate set of 72 positive and 14 negative scan inputs matched expectations. The Python test shape checker found no Python tests to inspect. The shell checks received manual review.
- Only the specified skill lines changed. One owner command, one data warning, both deletion limits, both smoke-test rules and the README credit remain. No mode or port text returned.

## Build review

The native OpenAI workers used gpt-6.3-astra at high effort. Dispatch a36ffbc1 reproduced the failure. Dispatches 9b21dd33 and d412653b wrote and strengthened the tests around adversarial run 11f8aa03. Dispatch 5dc5fd35 changed the skill and changelog.

Pat reviewed the staged patch through Claude CLI, claude-sonnet-5-6 high, session c0e28dd5-d255-4596-9f9f-6fec13558843. Two low findings. Clarified that the opener can start at column one. Kept the nested fixture because a scan with `--max-depth 3` demonstrably lost that file.

## Build handoff

The owner approved the feature-branch commit. Commit `12ff181` contains the skill, tests and changelog together. The branch advanced from `ef9c164` to `ab8b7d8` before the commit. The intervening changes came from master and cover other PRDs.

The native Claude CLI reached its weekly limit. Pat checked the commit through Kiro using claude-sonnet-5.6 at high effort, session sess_fc26ca12-568e-46a7-8090-991ee46e9eb6. The review found no blockers. The two low suggestions were to match the full exclusion sentence and merge the fixture loops. The existing checks cover the required exclusions and retain the original fixtures.

On `12ff181` all six scripts passed 418 tests with zero failures or skips. ShellCheck passed. The release gate exited 0 with 43 compatibility assertions on each of five interpreters. Autopilot verify returned 3 because it could not parse the shell summaries. It wrote no verification record. The review session must run its own gate.

Both tasks passed the style check. The Python split check did not apply to either task. The first task changed only disposable tests and had no separate patch review. No new assumptions.
