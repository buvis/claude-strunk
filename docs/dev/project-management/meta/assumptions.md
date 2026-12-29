# Assumption ledger

## PRD 00023-add-shell-patterns-skill-v1

### Task 1: Add shell-patterns skill with ruling probes and docs

- The launch prompt's request for release-checks output overrode the dispatch file's "never run dev/bin/release-checks".
- The audit request permits reading dev/bin and dev/tests, outside the file allowlist.
- The header comment of rulings.test.sh now names the shell facts and the rg and python3 needs.
- The AGENTS.md goal line reads "for Python, Rust, shell and the web".
- A PATH bash older than 4 counts the bash 4+ controls as one skip.
- The ruling 5 phrase uses $'...' quoting to avoid SC2016 without a suppression.
- The EXIT-trap probe's directory stays in the default mktemp location.

### Rework cycle 1, tasks 2-5

- Task 2: warden denied the implementor's one direct run of rulings.test.sh, so the fail-first proof of the new trap fixture was not run. The gate dev/bin/release-checks ran the script green.
- Task 3: `docs(...)` commits with no CHANGELOG entry, because the skill is unreleased and its "Added" entry covers it.
- Task 5: the line list counts a ruling 5 break for each EXIT trap with no `finished` flag, a clause that task 3 added.

## PRD 00023-add-shell-patterns-skill-v2

## 3: Prove fixture and ruling checks fail on mutations

- Tess assumed that a blank line or the next unindented bullet ends the EXIT rule. Pat found that a blank line can precede an indented continuation. Task 4 covers this case.
## 3: [D1] Tail sweep: dev/tests/hooks.test.sh

- For PRD 00018 v2 Ivan assumed the supplied skill text matched the worktree. The coordinator compared the full text before applying the patch. It matched.
