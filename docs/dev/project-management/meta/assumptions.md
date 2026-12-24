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
