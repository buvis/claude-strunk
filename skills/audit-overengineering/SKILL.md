---
name: audit-overengineering
description: Use when the user says "audit this codebase", "audit for over-engineering", "what can I delete from this repo", "find bloat". Whole-repo ranked delete/simplify list, no fixes applied.
---

review-overengineering, repo-wide. Scan the whole tree instead of a diff. Rank
findings biggest cut first.

## Tags

Same as review-overengineering:

- `delete:` dead code, unused flexibility, speculative feature. Replacement: nothing.
- `stdlib:` hand-rolled thing the standard library ships. Name the function.
- `native:` dependency or code doing what the platform already does. Name the feature.
- `yagni:` abstraction with one implementation, config nobody sets, layer with one caller.
- `shrink:` same logic, fewer lines. Show the shorter form.

## Hunt

Deps the stdlib or platform already ships, single-implementation interfaces,
factories with one product, wrappers that only delegate, files exporting one
thing, dead flags and config, hand-rolled stdlib.

## Output

One line per finding, ranked: `<tag> <what to cut>. <replacement>. [path]`.
End with `net: -<N> lines, -<M> deps possible.` Nothing to cut: `Lean already. Ship.`

## Boundaries

Complexity only, correctness bugs, security holes, and performance go to a
normal review pass. Never list for deletion: input validation at a trust
boundary, error handling that prevents data loss, security controls,
accessibility, anything the user asked for by name, hardware calibration
values. A single smoke test or `assert`-based self-check is the strunk
minimum, not bloat, never flag it for deletion. Lists findings, applies
nothing. One-shot.
