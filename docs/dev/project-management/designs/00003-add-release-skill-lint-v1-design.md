# Design: Add a skill-lint to the release preflight and CI

## Architecture fit

claude-strunk has exactly two executable surfaces today: `dev/bin/release` (a
thin shim to the shared `claude-plugins/scripts/release-plugin`) and
`dev/bin/release-checks` (a repo-local preflight the shared script calls
before it bumps versions). This PRD adds a third script, `dev/bin/lint-skills`,
at the same layer as `release-checks` — a standalone, dependency-free bash+jq
validator over `skills/*/SKILL.md` — and wires it into two call sites:
`release-checks` (so a release aborts on violation) and a new
`.github/workflows/lint.yml` (so every push/PR is gated, independent of
whether a release ever happens). Neither call site depends on the other;
`lint-skills` is the single source of truth both call.

## Module placement

- **New file**: `dev/bin/lint-skills` (executable, mode 100755) — the
  validator. No new directories.
- **New file**: `.github/workflows/lint.yml` — CI workflow, no custom actions
  beyond `actions/checkout@v4`.
- **Edit**: `dev/bin/release-checks` — append one call to `dev/bin/lint-skills`
  after its existing SKILL.md-presence loop.

## Interfaces & contracts

### `dev/bin/lint-skills`

```
Usage: dev/bin/lint-skills [skills-root]
  skills-root defaults to "skills" (relative to CWD)
  scans <skills-root>/*/ as skill directories
Exit: 0 all skills pass; 1 one or more violations found
Output: one line per violation to stdout, each of the exact shape
  "<skill_dir>/SKILL.md: <message>"
  (one line per check per skill directory; a skill dir can accumulate
  multiple violation lines, one per failed check)
  On exit 0: a single final summary line to stdout,
  "lint-skills: <n> skills, 0 violations"
  (not printed on failure — failure output is the violation lines
  themselves, consistent with release-checks' own style of silent-success
  scripts)
```

Script conventions (matching `dev/bin/release` / `dev/bin/release-checks`):
`#!/usr/bin/env bash`, `set -euo pipefail`, no piping into `head`/`tail`.
Accumulate violations and defer `exit 1` to the end of the script (do NOT
`exit 1` on the first violation) so one run reports every defect, not just
the first — this is what lets the acceptance test for Phase 1's task 2
("full current skill set passes") and the fixture tests both read a complete
violation list in one invocation.

Internal shape (bash functions, one per check, each echoing violation lines
and returning the violation count so the main loop can sum a total):

- `check_name_matches_dir "$skill_dir"` — reads the `name:` value from the
  YAML frontmatter block (the text between the first two lines that are
  exactly `---`) via a small `awk`/`sed` extraction (no `jq`; frontmatter is
  YAML, not JSON — `jq` is used only for the two manifest files in Phase 2).
  Extraction splits each frontmatter line on its **first** colon only (the
  `key:` prefix is `^[a-z_]+:`; the remainder, including any further colons,
  is the value verbatim) — this is the one extraction rule both
  `check_name_matches_dir` and `check_description` share. Violation:
  `name: 'X' does not match directory 'Y'` when they differ, or when no
  frontmatter block / no `name:` key is found at all
  (`missing frontmatter or name: key`).
- `check_single_skill_md "$skill_dir"` — counts files matching `SKILL.md`
  **case-insensitively** (`find "$skill_dir" -maxdepth 1 -iname 'SKILL.md'`)
  directly inside `$skill_dir` (not recursive — a skill dir has no
  subdirectories holding another `SKILL.md` today, and the PRD's "exactly one
  `SKILL.md` in the skill dir" means the dir itself). Case-insensitive
  matching is what makes `>1` reachable at all — a dir holding both `SKILL.md`
  and a stray `skill.md`/`Skill.MD` typo-duplicate (invisible on a
  case-insensitive filesystem like default macOS, but two distinct files on
  Linux CI runners) is exactly the realistic defect this branch exists to
  catch; under an exact-name match `>1` can never occur in one directory.
  Violation: `expected exactly one SKILL.md, found <n>` when `<n> != 1`. When
  `<n> == 0` this check fires alone; no other check can run without a file to
  read, so
  the main loop skips the remaining checks for that directory in that case
  and moves to the next skill dir.
- `check_description "$skill_dir"` — reads `description:` from frontmatter
  (same first-colon-split extraction as name). A YAML block scalar
  (`description: |` or `>`) is out of scope: every current skill uses a
  single-line `description:`, so the extraction only needs to handle "key:
  value on one line", optionally quoted. Quote handling: strip exactly one
  matching leading+trailing `"..."` or `'...'` pair if the value starts and
  ends with the same quote character; otherwise use the value as-is (no
  escape handling — no current skill quotes its description, so this is the
  simplest rule that doesn't mis-parse the existing corpus). Violations
  (independent, both can fire for one skill): `description missing` (no key
  found); `description does not start with a trigger-led phrase ("Use
  when")` (value's first 8 characters, after the quote-stripping above, are
  not exactly `Use when`); `description is <n> chars, exceeds 250` (length of
  the quote-stripped value > 250).
- `check_headings "$skill_dir"` — fence-aware heading scan: read the file
  line by line, toggle an `in_fence` flag on any line matching `^```` (three
  backticks, optionally followed by a language tag — the toggle does not
  inspect the tag, just the backtick run), and only test `^#{1,6} ` against
  lines where `in_fence` is false. This is what keeps
  `skills/python-patterns/SKILL.md`'s `# Mutable default argument` comment
  (inside a ` ```python ` fence) from being miscounted. For each heading found
  outside a fence, record `(level, text, line_number)` in order. Then apply
  two rules over the resulting ordered list:
  - **(a) no skipped levels**: consecutive headings `(L1, L2)` where
    `L2 > L1 + 1` violate. Violation:
    `heading level skips from <L1> to <L2> at line <n> ("<text>")`.
  - **(b) numbered siblings at one level**: group headings whose text matches
    `^([A-Za-z][A-Za-z0-9_-]*)\s+([0-9]+)\b` — a leading word-token
    (`Mode`/`Step`/etc.) immediately followed by a number, anywhere in the
    heading, with everything after the number (e.g. `: Visual Audit`)
    ignored — or `^([0-9]+)\.\s` (a bare `1.`/`2.` list-style heading). A
    bare-digit match has no prefix token to key a group on, so it groups by
    **contiguous run**, not by file-wide digit identity: consecutive bare-
    numbered headings (no non-bare-numbered heading between them) form one
    group; a non-bare-numbered heading in between starts a fresh group. This
    keeps two unrelated bare-numbered sections elsewhere in the same file
    (e.g. a `1.`/`2.` intro followed by prose then a later, legitimately
    different-level `1.`/`2.` checklist) from being merged into one group —
    the same false-positive class the design already guards against for the
    prefixed case (`Python 3` vs `Rust 2` staying in different groups by
    prefix), applied here via adjacency since there is no prefix to use.
    `check-python-compat/SKILL.md`'s existing `### 1. Determine target
    version` / `### 2. Scan...` / `### 3. Report findings` run (verified:
    `rg -n '^#{1,6} ' skills/check-python-compat/SKILL.md`) is exactly this
    contiguous-run case and must keep passing. This is a prefix match, not an
    end-of-line match: it must match the real heading text
    `## Mode 1: Generate Design System` / `### Mode 2: Visual Audit` /
    `### Mode 3: AI Slop Detection` (verified against
    `git show v0.1.3:skills/apply-design-system/SKILL.md`), not just the
    PRD's own `Mode 1`/`Mode 2` shorthand. Group headings by the captured
    prefix token (`Mode`, case-sensitive, exact match); within a group, every
    member must share one `level`. Violation: `numbered heading "<text>" at
    line <n> is level <L>, sibling "<other_text>" at line <m> is level <L2>`
    — this is the check that catches `## Mode 1: ...` vs `### Mode 2: ...`.
- `check_references "$skill_dir"` — scan the SKILL.md body (fences included —
  a reference can legitimately appear inside an example fence, so this check,
  unlike heading detection, does not skip fenced lines) for every backticked
  token or markdown link target that starts with `references/`, `scripts/`
  or `assets/` (regex: `` `(references|scripts|assets)/[^`]*` `` for
  backtick form, `\]\((references|scripts|assets)/[^)]*\)` for link form; a
  trailing `#fragment` or `?query` on the link form is stripped before
  resolution). For each match, resolve it relative to `$skill_dir` and test
  existence with `[ -e "$skill_dir/$match" ]`. Violation:
  `reference '<match>' does not resolve (expected <skill_dir>/<match>)`. No
  current skill has a `references/`/`scripts/`/`assets/` dir, so this check
  is exercised only by the test fixtures and future skills — it must not
  false-positive on the zero-match case (an empty grep result is "no
  violations", not an error).
- `check_slash_command "$skill_dir"` (nice-to-have) — grep the body for
  `/[a-z][a-z0-9-]*` immediately preceded by whitespace/backtick/start-of-line
  and followed by whitespace/backtick/punctuation, inside an "Invoke"-shaped
  sentence (the precise historical defect: an instruction telling the user to
  run `/skill-name`). Pragmatic pattern: a backticked token matching
  `` `/[a-z][a-z0-9-]+` `` anywhere in the body, since the plugin ships no
  `commands/` dir and so no SKILL.md can ever legitimately contain one.
  Violation: `found slash-command invocation '<token>' - this plugin ships no
  commands/`. This check is additive (nice-to-have in the PRD) and contributes
  to the same violation count / exit code as the five must-haves.

Main loop: `for skill_dir in "${skills_root}"/*/`, call `check_single_skill_md`
first — if it finds 0 files, print its violation line, add it to the running
total, and `continue` to the next `skill_dir` without calling any of the other
five checks for this directory (there is no file to read). If it finds exactly
1, run the remaining five checks and add each one's violation count to the
running total. (Finding `>1` is itself the violation; the remaining checks
still run against the lexically-first matching `SKILL.md`, since a second
malformed file existing doesn't make the first one's content worth skipping.)
After every directory has been visited, print `lint-skills: <n> skills, 0
violations` and `exit 0` only when the grand total across all directories is
0, else `exit 1` with no final summary line (no early exit from the loop
itself — every directory is always visited once).

### `dev/bin/release-checks` (edit)

Append, after the existing `for skill_dir in skills/*/; do ... done` loop and
before the file's end:

```bash
dev/bin/lint-skills
```

No argument — `release-checks` already runs with CWD = repo root (per its own
header comment), matching `lint-skills`'s `skills` default. `set -euo
pipefail` is already active in `release-checks`, so a non-zero `lint-skills`
exit aborts the preflight with no extra handling needed.

### `.github/workflows/lint.yml`

```yaml
name: lint
on:
  push:
    branches: [master]
  pull_request:
jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: lint skills
        run: dev/bin/lint-skills
      - name: validate manifests parse
        run: |
          jq empty .claude-plugin/plugin.json
          jq empty .claude-plugin/marketplace.json
      - name: validate manifest versions agree
        run: |
          plugin_version=$(jq -r '.version' .claude-plugin/plugin.json)
          marketplace_version=$(jq -r '.plugins[0].version' .claude-plugin/marketplace.json)
          if [ "$plugin_version" != "$marketplace_version" ]; then
            echo "version drift: plugin.json=$plugin_version marketplace.json=$marketplace_version" >&2
            exit 1
          fi
      - name: shellcheck (nice to have)
        run: shellcheck dev/bin/lint-skills
```

No secrets, no third-party actions beyond `actions/checkout`. The version
check intentionally reuses the exact fields the PRD names
(`.version` / `.plugins[0].version`) rather than the cross-repo upstream-fetch
approach in `claude-plugins/scripts/validate-versions.mjs` — that script
checks a *different* drift (marketplace vs. a plugin's own upstream repo,
across repos) and needs network access; this check is the same-repo,
no-network comparison the PRD actually asks for. The `shellcheck` step is the
PRD's own nice-to-have and is non-blocking only in the sense that the PRD
marks it optional scope — once added it runs with the same pass/fail
semantics as the rest of the job (no `continue-on-error`), since a shellcheck
step nobody has to pass is worse than no step.

## Data flow

1. **Local preflight**: `dev/bin/release` → `claude-plugins/scripts/release-plugin`
   → (repo-specific hook) `dev/bin/release-checks` → existing SKILL.md-presence
   loop → `dev/bin/lint-skills` (no args, CWD already repo root) → violations
   to stdout / exit code → `set -euo pipefail` propagates a non-zero exit as
   an aborted release.
2. **CI**: GitHub push/PR event → `actions/checkout` → `dev/bin/lint-skills`
   (same binary, same behavior, no environment difference) → manifest `jq`
   checks → job status (green/red) surfaces on the PR/commit.
   `dev/bin/lint-skills` has exactly one behavior regardless of caller — there
   is no "CI mode" vs "release mode".

## Reuse inventory

- `dev/bin/release-checks` (existing SKILL.md-presence loop) — reused as the
  call site; not absorbed into `lint-skills` itself since the PRD's acceptance
  criterion for task 1 is `lint-skills` run standalone, but the presence loop
  stays where it is (no instruction to delete/merge it; it is a strict subset
  of `check_single_skill_md`'s `<n> == 0` case, left alone per "surgical
  changes" — out of scope to remove pre-existing code the PRD didn't ask to
  touch).
- `shellcheck` (nice-to-have CI step) is scoped to `dev/bin/lint-skills` only,
  not `dev/bin/*` — `release` and `release-checks` predate this PRD and have
  not been verified clean against shellcheck; broadening the glob to
  pre-existing scripts this PRD did not touch risks a day-one red CI run for
  code outside its diff. Widening the glob to cover `release`/`release-checks`
  is a separate, out-of-scope cleanup if they're later found to pass (or are
  fixed to pass).
- `dev/bin/release` / `dev/bin/release-checks` — reused as the style template
  (shebang, `set -euo pipefail`, no `head`/`tail` piping, plain `echo ... >&2`
  error format).
- `claude-plugins/scripts/validate-versions.mjs` — read, NOT reused: it
  validates a different relationship (marketplace entry vs. upstream repo's
  own `plugin.json`, fetched over HTTP) than what this PRD asks for (local
  `plugin.json` vs. local `marketplace.json`, same repo, same commit). Nothing
  in it is directly callable for this PRD's check.
- `jq` — already a release-tooling dependency (used throughout
  `claude-plugins/scripts/release-plugin` per the PRD's own framing, "matching
  the existing release tooling"); no new dependency introduced.
- Nothing found for: a markdown heading parser, a YAML-frontmatter-in-bash
  extractor, or a fenced-code-aware line scanner anywhere in this repo or in
  `dev/bin/`. Greps tried: `rg -n "frontmatter|heading|fenced" dev/bin/`,
  `rg -nl "validate|lint" dev/`, `rg -n "^references/|\(references/|\[.*\]\(references" skills/*/SKILL.md`
  (confirms no skill today has a `references/` link, so check 5 has no
  existing positive case to reuse, only the zero-match path to keep green).
  `lint-skills` writes its own small awk/grep logic for these; no external
  markdown-parsing library is justified for ~11 single-file skills with no
  nested structure.

## Alternatives considered

1. **Single monolithic `awk` script, one pass, all checks inline** (smallest
   diff). Pro: fewer lines, one process per file. Con: five independent
   checks sharing one `awk` state machine is hard to extend (the PRD itself
   anticipates more checks arriving later via CI) and hard to get a clean
   per-check violation message from — `awk`'s single `-f` program would need
   its own dispatch table to attribute each violation to the right check.
   Rejected in favor of per-check bash functions calling small
   `awk`/`sed`/`grep` one-liners each, which keeps `set -euo pipefail`
   meaningful (a function's internal pipeline failure is locally
   diagnosable) and keeps each check's logic testable in isolation against
   the fixture fixtures the PRD's acceptance criteria require.
2. **Python script instead of bash+jq.** Pro: a real YAML/markdown parser
   available (`pyyaml`, `markdown-it`), less regex fragility. Con: the PRD
   explicitly asks to match existing release-tooling conventions
   ("bash plus jq, matching the existing release tooling") and this repo has
   zero Python dependency today; adding one for an 11-skill lint is a new
   toolchain requirement this plugin doesn't otherwise carry. Rejected — PRD
   constraint is explicit, not a style preference to weigh.
3. **Chosen: bash + jq (jq only for the two JSON manifests in Phase 2;
   frontmatter/markdown parsing is plain awk/sed/grep), per-check functions,
   one script covering all five checks plus the slash-command nice-to-have,
   deferred single exit at the end.** This is the PRD's own specified
   toolchain and the natural size for ~11 skills; no plugin boundary is
   crossed and no new runtime dependency (beyond the `jq` already assumed by
   `release-plugin`) is introduced.

The smallest-diff version (option 1) would be materially harder to extend
once CI (Phase 2) or future checks land; the chosen per-check-function
structure costs maybe 30-40 extra lines over a single `awk` program but buys
clean independent violation messages and isolated testability, which the
PRD's own acceptance criteria (prove each check against a fixture) require
anyway.

## Risks & edge cases

- **Frontmatter with `description:` spanning a block scalar (`|`/`>`).** All
  11 current skills use single-line `description:`; the design's extraction
  assumes that. If a future skill adopts a block scalar, `check_description`
  would mis-extract or find nothing and report `description missing` — a
  false positive, not a silent pass. Documented here rather than handled, to
  keep the diff proportional to the current corpus; the fix when it arrives
  is a small extraction-regex extension, not a redesign.
- **Numbered-sibling grouping false-positives on numbered prose, not
  headings.** The check only ever inspects heading lines (already
  fence-filtered and `^#` matched), so body text like "see step 1 and step 2"
  never enters the grouping logic. The risk is narrower: two *unrelated*
  headings that happen to both end in a digit (e.g. `## Python 3` and
  `### Rust 2` in some future skill) could be wrongly grouped as siblings if
  the shared-prefix regex is too loose. The design's grouping key is the
  *entire* non-numeric portion of the heading text, not just "ends in a
  digit", which keeps `Python 3` and `Rust 2` in different groups (different
  prefixes); a real false-positive would need two headings sharing both
  prefix and suffix text but differing only in the digit and the level,
  which is exactly the defect class this check must catch.
- **CI workflow drifts from the local preflight.** Both call the identical
  `dev/bin/lint-skills` binary with the identical default argument, so there
  is structurally no way for CI to pass something the local preflight would
  reject, or vice versa, short of an environment difference (shell version,
  `jq` version). `ubuntu-latest` ships bash 5 and jq; no version pin is added
  beyond what GitHub's runner image provides, which is consistent with the
  PRD's "no third-party actions beyond checkout" minimalism.
- **Likely next changes after this PRD** (per PRD 00003's own description,
  it "absorbs former PRD 00005" and the backlog already holds PRD 00007,
  "compat-verify script," clearly modeled on the same preflight-plus-CI
  pattern): (1) a `dev/bin/compat-verify` script following this same
  shape, wired into both `release-checks` and `lint.yml` — the design keeps
  `lint-skills` and the workflow file additive (new steps append cleanly)
  rather than a single opaque "run-all-checks" blob, so a second checker
  slots in beside it without restructuring; (2) PRD 00006 (publish GitHub
  Releases) will likely add a second job or step to a CI workflow file — this
  design's `lint.yml` is scoped narrowly to lint+manifest checks, leaving a
  release-publishing job free to live in the same file as an added `jobs:`
  entry or a separate workflow file, either compatible with what's shipped
  here. Nothing in this design boxes in either change.
- **`shellcheck` availability on `ubuntu-latest`.** It is preinstalled on
  GitHub's standard Ubuntu runner image; if that ever changes, the step fails
  loud (command not found) rather than silently skipping, which is the
  correct failure mode for a nice-to-have that's been added as a real gate.

## Test strategy outline

This repo is a pure markdown-skills plugin with no test framework (per the
docs-only-coverage-gate convention) — `lint-skills` is the first piece of
*executable* logic the repo has ever shipped, so its own test strategy is
exactly the two intent tests the PRD already specifies as acceptance
criteria, run as shell commands rather than a unit-test suite:

1. **Regression proof (Phase 0 task 2):** extract the pre-rewrite
   `apply-design-system/SKILL.md` (`git show v0.1.3:skills/apply-design-system/SKILL.md`)
   into a temp `skills-root`, run `dev/bin/lint-skills <tmp>/skills`, and
   assert non-zero exit with a `## Mode 1` vs `### Mode 2`/`### Mode 3`
   violation line present (`check_headings` rule b). Same invocation against
   the *current* `python-patterns` skill (used as the fence-false-positive
   control) must exit 0 with no heading violations.
2. **Full-corpus pass (Phase 1 task 2):** `dev/bin/lint-skills` with no
   argument (default `skills` root, from repo root) against the current 11
   skills must exit 0 and print `lint-skills: 11 skills, 0 violations`.
3. **CI fixture proofs (Phase 2 tasks 2-3):** a fixture skill dir under a
   temp root with a `name:` mismatching its directory, run through
   `dev/bin/lint-skills <tmp>/skills`, must exit non-zero; a fixture
   `plugin.json`/`marketplace.json` pair under a temp dir with the version
   bumped in only one, run through the workflow's own version-comparison
   commands (`jq -r ...` + string compare), must exit non-zero.

Each of these is a real regression test in the sense "watch it fail once
against the thing it's meant to catch" (the bug-fix discipline in
`AGENTS.md` "Testing") even though there is no `pytest`/`cargo test` runner —
the shell invocation itself *is* the test, and its exit code *is* the
assertion. No new test framework is introduced; coverage-gate marking for
this PRD's changed files is `n/a:shell script, no test framework in repo
(assertions are the acceptance-criteria shell invocations in Tasks)` per the
`docs-only-coverage-gate` convention — except this PRD is not docs-only (it
ships real bash), so the honest marking is `reviewed` with the above shell
invocations serving as the "tests" line, not `n/a`.

## Review log

dispatch 1 (claude): cardinal-sin 0, blocker 1, non-blocker 3, question 1

- Blocker (fixed): numbered-sibling regex was anchored to match a bare
  trailing/leading digit, which does not match the real v0.1.3 heading text
  (`## Mode 1: Generate Design System` etc. — digit is mid-line, followed by
  `: <title>`). Verified against `git show v0.1.3:...` directly. Regex
  rewritten to a prefix match (`^([A-Za-z][A-Za-z0-9_-]*)\s+([0-9]+)\b`)
  grouped by the captured prefix token.
- Non-blocking (fixed): frontmatter key:value split rule was unspecified for
  colons inside the value — pinned to "split on first colon only" for both
  name and description extraction.
- Non-blocking (fixed): per-directory early-continue on 0 SKILL.md files
  wasn't threaded into the main-loop description — spelled out explicitly,
  including the `>1` case (run remaining checks against the lexically-first
  match).
- Non-blocking (fixed): `shellcheck dev/bin/*` would gate pre-existing
  `release`/`release-checks` that were never verified clean — scoped to
  `dev/bin/lint-skills` only, with the wider glob noted as a separate
  out-of-scope cleanup.
- Question (fixed): quote-stripping rule for `description` was unstated —
  pinned to "strip one matching leading+trailing `"` or `'` pair if present,
  else use as-is; no escape handling (untested by current corpus)."

dispatch 2 (claude-fallback): cardinal-sin 0, blocker 0, non-blocker 2, question 0

codex dispatch failed (`sandbox_apply: Operation not permitted` blocked its
shell and both fallback readers; it returned an empty, unverified finding
list) — degraded to a fresh Claude reviewer per the codex-outage rule.

- Non-blocking (fixed): the bare-digit (`1.`/`2.`) branch of the
  numbered-sibling rule had no grouping key, so two unrelated bare-numbered
  sections elsewhere in one file could wrongly merge into one group. Fixed:
  bare-digit headings now group by contiguous run (a non-bare-numbered
  heading between them starts a fresh group), verified against
  `check-python-compat/SKILL.md`'s existing `1.`/`2.`/`3.` run, which must
  keep passing.
- Non-blocking (fixed): `check_single_skill_md`'s `>1` branch was
  unreachable under its stated exact-name match (no filesystem allows two
  identically-named files in one dir), leaving the glob an implementor would
  have to guess at. Fixed: the match is case-insensitive
  (`find -iname 'SKILL.md'`), which both makes `>1` reachable (a stray
  `skill.md` typo-duplicate, invisible on case-insensitive macOS but real on
  Linux CI) and is the actual defect class worth catching.

Everything else in dispatch 2 checked out: PRD Must-have list fully covered,
Mode 1/2/3 regex verified byte-for-byte against `v0.1.3`, CI YAML contains
all five required `rg` strings, manifest jq paths match the real
plugin.json/marketplace.json structure, skill count (11) matches `ls
skills/`. No cardinal sins apply to this scope.
