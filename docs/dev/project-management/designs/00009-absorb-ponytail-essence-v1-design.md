# Design: Absorb ponytail's essence into strunk

## Architecture fit

strunk today is pure markdown skills (`skills/<name>/SKILL.md`), zero hooks,
zero executable surface besides `dev/bin/*`. This PRD adds strunk's first
hook (`hooks/hooks.json` + `hooks/inject_doctrine.py` + `hooks/doctrine.txt`)
and its first always-on behavior (SessionStart). The hook layer sits beside
`skills/` and `dev/bin/` as a new top-level directory — no existing file
moves. The three ported skills land as ordinary `skills/<name>/SKILL.md`
entries, identical in shape to the eleven that already exist; they carry no
scripts and no shared code (the PRD's own call: "no shared scripts").

Source: ponytail 4.7.0 (`~/.claude/plugins/cache/ponytail/ponytail/4.7.0/`).
The doctrine text is distilled from `hooks/ponytail-instructions.js`'s
`getFallbackInstructions()` (the level-independent rules: the ladder, YAGNI,
the marker convention, the when-NOT-to-be-lazy carve-outs, the one-runnable-
check rule) — ponytail's `full`-mode SKILL.md body is NOT the source; running
its own `filterSkillBodyForMode(..., "full")` against the real
`skills/ponytail/SKILL.md` measures 4,001 bytes after the mode filter, almost
the entire skill (intensity table, worked examples, Rules, Output,
Boundaries). `getFallbackInstructions()` is leaner and level-independent by
construction, which is why it is the better source regardless of the exact
byte count of the alternative (frontmatter says intensity levels are
dropped). The three skills are
near-verbatim ports of `ponytail-review`, `ponytail-audit`, `ponytail-debt`
SKILL.md bodies with `ponytail` renamed to `strunk` throughout and the dual-
marker support added to `harvest-debt`'s grep.

## Module placement

- **New file**: `hooks/hooks.json` — registers `inject_doctrine.py` on
  `SessionStart`, no matcher (fires on every source: `startup`, `resume`,
  `clear`, `compact`).
- **New file**: `hooks/inject_doctrine.py` — the hook entry point.
- **New file**: `hooks/doctrine.txt` — the doctrine text, <= 600 bytes,
  read by `inject_doctrine.py` at runtime.
- **New file**: `skills/review-overengineering/SKILL.md`.
- **New file**: `skills/audit-overengineering/SKILL.md`.
- **New file**: `skills/harvest-debt/SKILL.md`.
- **Edit**: `CHANGELOG.md` — `[Unreleased]` → `Added` entries.
- **Edit**: `README.md` — one skill-table row per new skill, kill-switch note.

## Interfaces & contracts

### `hooks/doctrine.txt`

Plain text, no frontmatter, <= 600 bytes (`wc -c`). Must contain every
PRD-named element, grep-checkable: `ladder`, `YAGNI`, `strunk:`, `trust`,
`calibration`, `runnable check`. Opens with a one-line attribution to strunk
(unattributed hook context gets silently refused per memory
`project-hook-injected-context-is-obeyed` — the attribution line counts
against the 600-byte budget). The `wc -c <= 600` check in Test Strategy is a
hard gate FOR THIS PRD — it must pass before this PRD is done. "Gate, not
law" (PRD Risks) means only that a *later* PRD may deliberately raise the
ceiling if drift appears; it is not license to skip this PRD's own check.
Exact text (497 bytes, verified with `wc -c`):

```
strunk doctrine: before writing code, climb the ladder - exists already? stdlib? native platform feature? installed dep? one line? else minimum code (YAGNI). No unrequested abstractions, no avoidable deps, delete over addition. Mark deliberate shortcuts `strunk: <ceiling>, <upgrade path>`. Never simplify away: trust-boundary input validation, data-loss-safe error handling, security, accessibility, explicit user requests, hardware calibration values. Non-trivial logic ships one runnable check.
```

### `hooks/inject_doctrine.py`

```
Entry point: main() -> int, called as `if __name__ == "__main__": sys.exit(main())`
Behavior:
  - if os.environ.get("STRUNK_NO_DOCTRINE") == "1": print nothing, return 0
  - else: read doctrine.txt from the same directory as this file
    (pathlib.Path(__file__).parent / "doctrine.txt"), print its contents
    verbatim to stdout (SessionStart stdout becomes model context — no
    hookSpecificOutput JSON needed; this is documented SessionStart
    behavior, not something loupe's session_start.py demonstrates — that
    hook deliberately prints nothing, it only resets runtime state), return 0
  - any exception (e.g. doctrine.txt missing from a broken install):
    catch, print nothing, return 0 — never block session start
No stdin parsing needed: the hook's behavior does not depend on the
SessionStart payload (source, cwd), only on the env var and the sibling file.
```

### `hooks/hooks.json`

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3 ${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

No matcher object (fires on every SessionStart source, matching loupe's
`session_start.py` registration) — unlike loupe, this hook has no
`compact`-vs-fresh distinction to make, so there is nothing to filter on.

### `skills/review-overengineering/SKILL.md`

Frontmatter (description <= 250 chars, verified with `wc -c`):
```
name: review-overengineering
description: Code review for over-engineering only - reinvented stdlib,
  unneeded deps, speculative abstractions. One line per finding: cut +
  replacement. Use when the user says "review for over-engineering", "what
  can we delete", "is this over-engineered".
```
Body: verbatim port of `ponytail-review/SKILL.md`'s body (Format/Tags/
Examples/Scoring/Boundaries sections unchanged in substance) with the
`/ponytail-review` command reference dropped (strunk has no `commands/`,
per the Key Invariant "there are NO `commands/`") and the closing line
changed to `"stop review-overengineering" or "normal mode": revert to
verbose review style.`

### `skills/audit-overengineering/SKILL.md`

Frontmatter (description <= 250 chars, verified with `wc -c`):
```
name: audit-overengineering
description: Whole-repo over-engineering audit - ranked delete/simplify/
  replace-with-stdlib list, no fixes applied. Use when the user says "audit
  this codebase", "audit for over-engineering", "what can I delete from
  this repo", "find bloat".
```
Body: verbatim port of `ponytail-audit/SKILL.md` with the self-reference
retitled to `review-overengineering, repo-wide` (was `ponytail-review,
repo-wide`), `/ponytail-audit` command reference dropped, closing line
`"stop audit-overengineering" or "normal mode" to revert.`

### `skills/harvest-debt/SKILL.md`

Frontmatter (description <= 250 chars, verified with `wc -c`):
```
name: harvest-debt
description: Harvest `strunk:` and legacy `ponytail:` shortcut comments into
  a debt ledger so deferrals don't rot silently. Use when the user says
  "harvest debt", "what did strunk defer", "list the shortcuts", "debt
  ledger". One-shot, changes nothing.
```
Body: port of `ponytail-debt/SKILL.md` with the marker grammar and the
grep pattern widened to match BOTH markers permanently (PRD risk "Legacy
`ponytail:` markers orphaned" — this is the fixed point, not a migration
step):

```
## Scan

Grep the repo for either comment marker. Switched from ponytail's `grep -rnE`
to `rg -n` (ripgrep): same regex semantics, but `rg` also skips
`.gitignore`d paths by default, which is what satisfies "skipping
`node_modules`, `.git`, and build output" here — unlike plain `grep`, no
separate exclude flags are needed as long as those paths are gitignored:

`rg -n '(#|//) ?(strunk|ponytail):' .`

Each hit is one ledger row, tagged with which marker it used (`strunk` or
`ponytail` — a `ponytail:` hit is legacy debt from before the cutover, still
real debt, still worth a row). The comment prefix keeps prose that merely
mentions either convention out of the ledger.
```
followed by the same Output/Boundaries sections as `ponytail-debt`, with
the convention line reading `The convention is `strunk: <ceiling>, <upgrade
path>` (or legacy `ponytail: <ceiling>, <upgrade path>`)`, and the closing
line `"stop harvest-debt" or "normal mode" to revert.`

### `CHANGELOG.md` entry (under `## [Unreleased]` → `### Added`)

```
- **strunk**: SessionStart hook injects a <= 600-byte build-minimalism
  doctrine (the ladder, YAGNI, deletion-over-addition, `strunk:` shortcut
  markers) into every session. Opt out with `STRUNK_NO_DOCTRINE=1`.
- **strunk**: `review-overengineering`, `audit-overengineering`, and
  `harvest-debt` skills — over-engineering review, whole-repo audit, and
  shortcut-marker ledger (matches both `strunk:` and legacy `ponytail:`
  markers). Ported from the ponytail plugin; intensity levels (lite/full/
  ultra) are dropped — the doctrine runs at one fixed level.
```

### `README.md` additions

One row per new skill in the existing skill table (same columns as the
eleven current rows), plus a line in whatever section documents
environment-variable opt-outs (or a new one-line "Opt out" note beside the
doctrine hook's row) naming `STRUNK_NO_DOCTRINE=1`.

## Data flow

1. **Session start** (any source): Claude Code runs `hooks.json`'s
   `SessionStart` entry → `inject_doctrine.py` → reads `doctrine.txt` next to
   itself → prints it to stdout (unless `STRUNK_NO_DOCTRINE=1`) → Claude Code
   folds stdout into the model's context for that session. No state, no
   persistence, no interaction with any other strunk file at runtime.
2. **Skill invocation** (`review-overengineering` / `audit-overengineering`
   / `harvest-debt`): triggered by the model matching the skill's
   `description`/keywords against the conversation, exactly like strunk's
   eleven existing skills — no new dispatch mechanism. Each skill reads the
   working tree (`git diff` for review, the repo tree for audit/harvest) and
   emits its report; none write files.

## Reuse inventory

- `hooks/ponytail-instructions.js`'s `getFallbackInstructions()` (ponytail
  4.7.0) — source text for `doctrine.txt`'s distillation; not reused as
  code (JS, mode-aware, over budget), only as prose to compress.
- `skills/ponytail-review/SKILL.md`, `skills/ponytail-audit/SKILL.md`,
  `skills/ponytail-debt/SKILL.md` (ponytail 4.7.0) — reused near-verbatim,
  per module placement above.
- `/Users/bob/.claude/plugins/cache/buvis-plugins/loupe/0.3.0/hooks/session_start.py` —
  reused only for the "parse defensively, catch all exceptions, fail open,
  exit 0" convention; it does NOT demonstrate stdout-as-context (that hook
  prints nothing by design, it only resets state). No shared code
  (different plugin, different runtime constraints), pattern only.
- nothing found for "existing strunk hook infrastructure to extend" —
  greps tried: `rg -n "SessionStart" .`, `rg --files -g 'hooks.json' .`,
  `ls hooks/` (directory does not exist). strunk has no hooks today; this
  PRD creates the directory.
- nothing found for "existing doctrine/minimalism text already in strunk" —
  greps tried: `rg -ni "yagni|minimalism|over-engineer" skills/ README.md`
  (hits only inside `skills/*/SKILL.md` which are about unrelated domains —
  python/rust/web patterns — not a build-minimalism doctrine).

## Alternatives considered

1. **One combined `skills/over-engineering/SKILL.md` instead of three
   skills.** Smallest-diff option: one file, one frontmatter block, fewer
   validator runs. Rejected: the PRD explicitly asks for three skills with
   three distinct trigger phrases (review vs. whole-repo audit vs. debt
   ledger are different invocation moments — mid-review, periodic health
   check, "what did we defer"); merging them would blur the `description`
   triggers the create-skill validator checks and would force one skill's
   body to carry three unrelated `## Scan`/`## Format` sections. The PRD's
   own repo structure table names three separate files.
2. **A Python-rendered doctrine (compute the ladder text at hook-run time
   instead of a static `doctrine.txt`).** Rejected: nothing in the PRD
   varies per-run (no intensity levels, no env-driven content beyond the
   one kill-switch), so computing text at runtime buys nothing over a
   static file and adds a failure mode (a bug in the renderer vs. a dead-
   simple read). Static `doctrine.txt` is also what makes the `wc -c` gate
   in Success Metrics checkable without running Python.
3. **Chosen: static `doctrine.txt` + thin `inject_doctrine.py` reader, three
   independent skill ports.** Matches the PRD's explicit file layout exactly
   (Structural Decomposition section), keeps every piece independently
   testable (`wc -c` on the text file; `echo '{}' | python3
   inject_doctrine.py` on the hook; the create-skill validator on each
   skill), and costs one extra file (`doctrine.txt` separate from the .py)
   over inlining the string in Python — that extra file is what makes the
   byte-budget gate trivial to run without invoking Python at all.

## Risks & edge cases

- **`doctrine.txt` missing or unreadable at runtime** (a broken install, a
  packaging bug that drops the file): `inject_doctrine.py`'s broad
  `except Exception` catches the `FileNotFoundError`/`OSError`, prints
  nothing, returns 0 — session start is never blocked. The PRD's own
  Test Strategy names this as the Error case.
- **`STRUNK_NO_DOCTRINE=1` set by a shell profile, not realized until a
  session silently boots without the doctrine**: by design (public
  opt-out); no mitigation needed beyond the README naming the var clearly.
- **Doctrine too terse to steer behavior** (PRD's own risk): this design
  keeps every imperative clause from the ladder/YAGNI/marker/carve-outs
  list verbatim rather than paraphrasing further to save bytes; the 103
  spare bytes under the 600 budget are headroom for exactly this, not
  wasted slack.
- **Likely next changes after this PRD:**
  1. The operator's actual ponytail → strunk cutover on the live machine
     (uninstall ponytail, verify strunk's hook fires) — explicitly out of
     scope here (PRD's own "not part of this PRD" line), but this design's
     file layout and kill-switch are what that cutover will depend on; no
     interface here should need to change for it.
  2. A request to grow the doctrine budget if behavior drift appears (PRD's
     own mitigation: "it is a gate, not a law"). This design keeps
     `doctrine.txt` a flat text file precisely so growing it later is a
     one-file edit, not a code change.
  3. Deleting stub `ponytail:` support from `harvest-debt` once a future
     audit confirms zero remaining `ponytail:` markers across the
     operator's repos — this design's dual-marker grep is written so that
     removal is a one-line diff (drop the `|ponytail` alternation) rather
     than a rewrite.

## Test strategy outline

- **Doctrine budget**: `wc -c hooks/doctrine.txt` <= 600; `rg` for each of
  `ladder`, `YAGNI`, `strunk:`, `trust`, `calibration`, `runnable check`
  inside it, each must hit.
- **Hook pipe tests**: `echo '{}' | python3 hooks/inject_doctrine.py` prints
  the doctrine, exit 0; `STRUNK_NO_DOCTRINE=1 python3 hooks/inject_doctrine.py`
  (no stdin needed since the hook never parses it) prints nothing, exit 0;
  `jq -e '.hooks.SessionStart' hooks/hooks.json` succeeds.
- **Skill validator**: create-skill validator green on all three new
  `SKILL.md` files; descriptions <= 250 chars.
- **harvest-debt dual-marker fixture**: a scratch file containing one
  `# strunk: <ceiling>, <upgrade>` line and one `# ponytail: <ceiling>,
  <upgrade>` line; the documented `rg` command in the skill body must
  report both lines (manually run as part of task acceptance — no test
  framework exists in this repo, per capsule's Project Memories note on
  the docs-only coverage gate; this repo has no runnable test suite, these
  are all manual acceptance checks per the PRD's own Acceptance lines).
- **Docs**: `rg -c "review-overengineering|audit-overengineering|harvest-debt" README.md`
  >= 3; `rg -c "STRUNK_NO_DOCTRINE" README.md CHANGELOG.md` >= 1 each;
  `rg -n "intensity" CHANGELOG.md` hits above the `## [0.2.0]` line.

## Review log

- Non-blocker: grep->rg tool substitution in harvest-debt's port changes
  default exclusion behavior (relies on `.gitignore`); now noted explicitly
  in the Interfaces section rather than left implicit.
- Question: resolved — clarified that the `wc -c <= 600` test-strategy check
  is a hard gate for this PRD; "gate not law" only licenses a future PRD to
  raise the ceiling.
- Question (dispatch 2): whether the leading two words "strunk doctrine:"
  satisfy the attribution bar the cited memory sets is not independently
  checkable from this repo (the memory lives in the operator's global
  memory store, not this repo). Not fixed — recorded as a non-blocking
  residual risk: if the doctrine is ever silently refused in practice, the
  fix is a more explicit attribution sentence, a one-file edit.
- Non-blocker (dispatch 2): the byte-count claim for ponytail's full-mode
  SKILL.md was wrong (said 3,247, a stray echo of an unrelated PRD figure);
  corrected to the measured 4,001 bytes in Architecture fit.

- Dispatch 2's byte-count blocker (ponytail full-mode SKILL.md size) and its
  fix were re-verified in dispatch 3 by actually running
  `filterSkillBodyForMode(body, "full")` against the real
  `skills/ponytail/SKILL.md`: measured 4,001 bytes, matching the corrected
  text exactly. No cardinal sins or blockers remain open.

dispatch 1 (claude): cardinal-sin 0, blocker 1, non-blocker 2, question 1
dispatch 2: codex unavailable, Claude fallback
dispatch 2 (claude-fallback): cardinal-sin 0, blocker 1, non-blocker 2, question 1
dispatch 3: codex unavailable, Claude fallback
dispatch 3 (claude-fallback): cardinal-sin 0, blocker 0, non-blocker 0, question 0
