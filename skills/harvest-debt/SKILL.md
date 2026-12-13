---
name: harvest-debt
description: Use when the user says "harvest debt", "what did strunk defer", "list the shortcuts", "debt ledger". Harvests strunk and legacy ponytail shortcut-comment markers into a debt ledger.
---

Every deliberate strunk shortcut is marked with a `strunk:` comment naming
its ceiling and upgrade path (legacy repos may still carry `ponytail:`
comments from before the cutover). This collects them into one ledger so a
deferral can't quietly become permanent.

## Scan

Grep the repo for either comment marker. Switched from ponytail's `grep -rnE`
to `rg -n` (ripgrep): same regex semantics, but `rg` also skips
`.gitignore`d paths by default, which is what satisfies "skipping
`node_modules` and build output" here, as long as those paths are
gitignored. `--hidden` keeps dot-directories such as `.github/` in the scan;
the glob then leaves `.git` out:

`rg -n --hidden -g '!.git' '(#|//|/\*|--) ?(strunk|ponytail):' .`

Each hit is one ledger row, tagged with which marker it used (`strunk` or
`ponytail` - a `ponytail:` hit is legacy debt from before the cutover, still
real debt, still worth a row). The comment prefix (`#`, `//`, `/*` or `--`,
which also matches inside `<!--`) keeps prose that merely mentions either
convention out of the ledger. A marker in another comment style is not
found: say so when the repo uses one.

## Output

One row per marker, grouped by file:

`<file>:<line> — <what was simplified>. ceiling: <the limit named>. upgrade: <the trigger to revisit>.`

The convention is `strunk: <ceiling>, <upgrade path>` (or legacy `ponytail:
<ceiling>, <upgrade path>`), so pull the ceiling and the trigger straight
from the comment. Want an owner per row too? add `git blame -L<line>,<line>`.

Flag the rot risk: any marker comment that names no upgrade path or
trigger gets a `no-trigger` tag, those are the ones that silently rot.

End with `<N> markers, <M> with no trigger.` Nothing found: `No strunk: or ponytail: debt. Clean ledger.`

## Boundaries

Reads and reports only, changes nothing. To persist it, ask and it writes the
ledger to a file (e.g. `STRUNK-DEBT.md`). One-shot. "stop harvest-debt" or
"normal mode" to revert.
