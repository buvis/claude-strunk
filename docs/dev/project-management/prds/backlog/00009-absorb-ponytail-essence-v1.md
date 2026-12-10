# Absorb ponytail's essence into strunk

> Source decision: 2026-07-14 setup-review findings walkthrough (finding 3, option
> "extract ponytail's essence into strunk"), full review at
> `~/.claude/docs/dev/project-management/audit-results/2026-07-14-claude-setup-brutal-review.md` (U8).

## Overview

### Problem Statement

The operator's build-minimalism doctrine lives in a third-party plugin (ponytail
4.7.0, DietrichGebert/ponytail) that injects a 4,530-byte prompt into EVERY
session start, prepends a "STATUSLINE SETUP NEEDED" nag each session because no
statusline is configured, and spawns a mode-tracker process on every user
prompt. The policy is permanent (level "full", never switched), so the plugin's
flexibility is unused overhead. strunk is buvis's own style plugin; "omit
needless words" is its namesake rule, and this doctrine belongs in it, terse
and owned.

### Target Users

Solo operator (every interactive session on the machine pays the injection);
strunk's public users gain an opt-out-able minimalism doctrine and three
over-engineering tools.

### Success Metrics

- strunk's injected doctrine is <= 600 bytes on disk (`wc -c` on the template).
- Session boot on the operator machine carries neither the PONYTAIL block nor
  the STATUSLINE nag: `rg -c ponytail ~/.claude/settings.json` exits 1,
  `~/.claude/plugins/cache/ponytail` and `~/.claude/.ponytail-active` absent.
- Three ported skills pass the create-skill validator.
- `harvest-debt` reports BOTH legacy `ponytail:` and new `strunk:` markers.

## Functional Decomposition

### Capability: Doctrine injection
Own the always-on minimalism policy inside strunk.

#### Feature: Terse doctrine hook
- **Description**: SessionStart hook prints a <= 600-byte build-minimalism doctrine.
- **Inputs**: none at runtime; doctrine text distilled from ponytail 4.7.0's
  `ponytail-instructions.js` covering exactly: the 6-rung ladder (exists? /
  stdlib? / native platform? / installed dep? / one line? / minimum code),
  YAGNI reflex, deletion-over-addition, the shortcut-marker comment convention
  (`strunk:` with named ceiling and upgrade path), when-NOT-to-be-lazy
  carve-outs (trust-boundary validation, data-loss error handling, security,
  accessibility, explicit requests, hardware calibration knobs), and the
  one-runnable-check rule for non-trivial logic.
- **Outputs**: doctrine block on stdout (becomes session context); nothing else.
- **Behavior**: Python hook per the claude-tooling rule (never bash/js);
  registered in `hooks/hooks.json` as SessionStart via
  `python3 ${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py`; env kill-switch
  `STRUNK_NO_DOCTRINE=1` prints nothing and exits 0 (public users can opt out).
  Intensity levels (lite/full/ultra) are consciously DROPPED - the operator
  runs full permanently; CHANGELOG names the drop.

### Capability: Over-engineering toolkit
Port ponytail's three companion skills as strunk skills.

#### Feature: review-overengineering skill
- **Description**: review the current diff exclusively for over-engineering
  (reinvented stdlib, unneeded deps, speculative abstractions, dead flexibility).
- **Inputs**: working-tree diff of the current repo.
- **Outputs**: one line per finding: location, what to cut, what replaces it.
- **Behavior**: port of ponytail-review; complements correctness review, hunts
  only complexity.

#### Feature: audit-overengineering skill
- **Description**: whole-repo scan producing a ranked delete/simplify/replace list.
- **Inputs**: repo root.
- **Outputs**: one-shot ranked report; applies no fixes.
- **Behavior**: port of ponytail-audit.

#### Feature: harvest-debt skill
- **Description**: harvest deliberate-shortcut markers into a debt ledger.
- **Inputs**: repo tree; marker grammar.
- **Outputs**: ledger report grouping marker, ceiling, upgrade path, location.
- **Behavior**: port of ponytail-debt; MUST match both `strunk:` (new) and
  `ponytail:` (legacy - existing repos carry these) comment markers.

### Capability: Release and operator cutover
Ship it, then remove ponytail from the operator machine.

#### Feature: strunk minor release
- **Description**: release the hook + three skills as a strunk minor version.
- **Inputs**: green validator runs; CHANGELOG entries (Added: doctrine hook,
  three skills; note: intensity levels consciously dropped).
- **Outputs**: published release via `dev/bin/release minor`.
- **Behavior**: standard buvis plugin release flow.

#### Feature: ponytail removal
- **Description**: uninstall ponytail and its marketplace on the operator machine.
- **Inputs**: Premise (re-check at execution): `ponytail@ponytail` still present
  in `~/.claude/plugins/installed_plugins.json` and the upgraded strunk release
  is installed locally; if either fails, skip and report.
- **Outputs**: `claude plugin uninstall ponytail@ponytail`;
  `claude plugin marketplace remove ponytail`; `~/.claude/plugins/cache/ponytail`
  and `~/.claude/.ponytail-active` removed; settings.json carries no ponytail
  entries.
- **Behavior**: removal only after the strunk release is installed and its
  SessionStart hook verified (never a window with neither doctrine source).

## Structural Decomposition

### Repository Structure

```
claude-strunk/
├── hooks/
│   ├── hooks.json                       # Maps to: Doctrine injection (SessionStart registration)
│   ├── inject_doctrine.py               # Maps to: Terse doctrine hook
│   └── doctrine.txt                     # Maps to: Terse doctrine hook (<=600-byte text, wc -c gated)
├── skills/
│   ├── review-overengineering/SKILL.md  # Maps to: review-overengineering skill
│   ├── audit-overengineering/SKILL.md   # Maps to: audit-overengineering skill
│   └── harvest-debt/SKILL.md            # Maps to: harvest-debt skill
└── CHANGELOG.md                         # Maps to: strunk minor release
```

### Module: doctrine hook
- **Maps to capability**: Doctrine injection
- **Responsibility**: print the doctrine (or nothing under `STRUNK_NO_DOCTRINE=1`)
- **Exports**:
  - `main()` - reads `doctrine.txt` next to itself, prints it, exits 0

### Module: over-engineering skills
- **Maps to capability**: Over-engineering toolkit
- **Responsibility**: three self-contained SKILL.md ports (no shared scripts)
- **Exports**: skill entries `review-overengineering`, `audit-overengineering`,
  `harvest-debt`

### Module: release + cutover
- **Maps to capability**: Release and operator cutover
- **Responsibility**: CHANGELOG, version bump, publish, operator-machine removal
- **Exports**: released strunk minor; ponytail-free operator settings

## Dependency Graph

### Foundation Layer (Phase 0)
No dependencies - built first.

- **doctrine hook**: doctrine.txt + inject_doctrine.py + hooks.json registration

### Core Layer (Phase 1)
- **over-engineering skills**: Depends on [nothing functionally; sequenced after
  the hook so validator fixes land once]

### Integration Layer (Phase 2)
- **release + cutover**: Depends on [doctrine hook, over-engineering skills]

## Implementation Phases

### Phase 0: Foundation
**Goal**: Doctrine owned by strunk, terse, opt-out-able.

**Tasks**:
- [ ] Distill doctrine.txt from ponytail-instructions.js (no deps) - Acceptance:
  `wc -c hooks/doctrine.txt` <= 600; text names every element listed in the
  Feature's Inputs (grep-checkable: "ladder", "YAGNI", "strunk:", "trust",
  "calibration", "runnable check").
- [ ] inject_doctrine.py + hooks.json registration (no deps) - Acceptance:
  `echo '{}' | python3 hooks/inject_doctrine.py` prints the doctrine, exit 0;
  `STRUNK_NO_DOCTRINE=1 python3 hooks/inject_doctrine.py` prints nothing, exit 0;
  `jq -e '.hooks.SessionStart' hooks/hooks.json` succeeds.

**Exit Criteria**: hook pipe-test green; doctrine within budget.

### Phase 1: Core
**Goal**: The three tools exist as strunk skills.

**Tasks**:
- [ ] Port review-overengineering + audit-overengineering (depends on: Phase 0) -
  Acceptance: create-skill validator green for both; descriptions <= 250 chars.
- [ ] Port harvest-debt with dual-marker support (depends on: Phase 0) -
  Acceptance: validator green; on a fixture file containing one `ponytail:` and
  one `strunk:` comment, the documented harvest command reports both.

**Exit Criteria**: three validator-green skills in the repo.

### Phase 2: Integration
**Goal**: Shipped, and ponytail gone from the operator machine.

**Tasks**:
- [ ] Release strunk minor (depends on: Phase 1) - Acceptance: `dev/bin/release
  minor` succeeds; CHANGELOG lists the hook, three skills, and the dropped
  intensity levels.
- [ ] Operator cutover (depends on: release; premise re-checks per Feature) -
  Acceptance: upgraded strunk installed locally and hook verified via pipe-test;
  then `rg -c ponytail ~/.claude/settings.json` exits 1;
  `~/.claude/plugins/cache/ponytail` and `~/.claude/.ponytail-active` absent;
  `~/.claude/plugins/installed_plugins.json` has no ponytail entry.

**Exit Criteria**: Success Metrics all verifiably true.

## Test Strategy

### Critical Scenarios
- **Happy path**: fresh session on a strunk-enabled machine → Expected: <= 600-byte
  doctrine in context, no PONYTAIL block, no statusline nag.
- **Edge case**: `STRUNK_NO_DOCTRINE=1` set → Expected: hook prints nothing,
  exits 0, session boots clean.
- **Error case**: doctrine.txt missing from the installed plugin → Expected:
  hook exits 0 printing nothing (never blocks session start); validator/release
  gate makes this unreachable in a published version.

## Risks

- **Doctrine too terse to steer behavior**: keep imperative ladder lines verbatim;
  if drift appears, grow the budget deliberately (it is a gate, not a law).
- **Public strunk users get an unwanted doctrine**: `STRUNK_NO_DOCTRINE=1`
  kill-switch, named in the README and CHANGELOG.
- **Removal window with neither doctrine source**: cutover task orders strunk
  install + pipe-test verification BEFORE ponytail uninstall.
- **Legacy `ponytail:` markers orphaned**: harvest-debt matches both markers
  permanently; the fixture test pins it.
- **Premise drift (noted 2026-09-05)**: `~/.claude/settings.json` now carries a
  `statusLine` block that runs the ponytail badge script (buvis `a99cdf8a`), so
  the STATUSLINE nag no longer fires and the Problem Statement's "no statusline
  is configured" is stale. Mitigation: the cutover deletes that block together
  with `enabledPlugins["ponytail@ponytail"]` and `extraKnownMarketplaces.ponytail`,
  otherwise the status line errors once the plugin is gone.
- **Unattributed doctrine gets refused (noted 2026-09-05)**: measured 2026-08
  (memory `project-hook-injected-context-is-obeyed`), attributed hook context is
  obeyed and unattributed injections are refused. Mitigation: open the doctrine
  text with a one-line attribution to strunk; it counts toward the 600-byte budget.
- **Dropping lite/ultra/off looks lossy (noted 2026-09-05)**: zero ponytail
  commands, skill invocations, or level switches across 3,247 archived
  transcripts, so the CHANGELOG note can state the drop loses nothing in practice.
