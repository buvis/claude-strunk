---
default_model: opus
model_tier_rationale: concurrency (one delivery per skill across simultaneous calls) and an invented state contract; both decide correctness
---

# Ship ruling delivery by file type in the plugin

Source: `docs/dev/project-management/intake/processed/00026-ship-ruling-delivery-hook/discovery.md`

## Overview

### Problem Statement
The plugin relies on the model to invoke a skill from its description. `README.md` says firing is not guaranteed. The owner's private hook (`~/.claude/hooks/strunk-ruling-inject.py`) injects skill bodies for mapped files, so the owner gets the rulings each time and a public user gets them when the model chooses. The private hook also depends on this repo with no contract: it hardcodes skill names, finds the plugin cache by a version glob and needs a private test to catch renames.

Wanted: the plugin ships the delivery, as a PreToolUse hook that is on by default.

### Target Users
Every user of the plugin, in the parent session and in each subagent. The owner, who can retire the private hook after release (outside this PRD).

### Success Metrics
- `dev/tests/delivery.test.sh` passes every case in "Test Strategy".
- `dev/bin/release-checks` is green, including the check that every mapped skill has a `skills/<name>/SKILL.md`.
- With `STRUNK_NO_DELIVERY=1` the hook prints nothing for every mapped extension.

## Functional Decomposition

### Capability: Map a file path to skills
Decide which skills a tool call on one file path is due.

#### Feature: Extension map
- **Description**: Map the final extension of `tool_input.file_path`, lowercased, to skill names. (unverified library claim)
- **Inputs**: a path string.
- **Outputs**: an ordered list of skill names, empty when the extension is not mapped.
- **Behavior**: the v1 map is closed:
  - `.py`, `.pyi`: `python-patterns`.
  - `.rs`: `rust-patterns`.
  - `.sh`, `.bash`: `shell-patterns`.
  - `.svelte`: `frontend-patterns`, `web-patterns`.
  - `.css`, `.html`, `.vue`: `web-patterns`.
  - Nothing else is mapped. `web-security`, `web-performance`, `apply-design-system`, `check-python-compat` and the three overengineering skills are never delivered by file type. `.ts`, `.tsx`, `.jsx`, `.md` and config files are unmapped.

#### Feature: Test-path extras
- **Description**: A test path adds testing skills to the normal set, after it.
- **Inputs**: a path string.
- **Outputs**: the extra skill names.
- **Behavior**: a path is a test path when any directory component (split on both `/` and `\`) equals `test` or `tests`, or the filename matches `test_*.py`, `*_test.py` or `*_test.rs`. `tests/types.pyi` qualifies. `contest/types.pyi` does not. Extras: `.py`, `.pyi` add `python-testing`; `.rs` adds `rust-testing`; `.svelte`, `.css`, `.html`, `.vue` add `e2e-testing`; `.sh`, `.bash` add nothing. A fresh `tests/App.svelte` yields `frontend-patterns`, `web-patterns`, `e2e-testing`.

### Capability: Deliver once per agent
Send each skill at most once per `(session_id, agent_id)`.

#### Feature: Delivery state
- **Description**: Record which skills an agent already received.
- **Inputs**: `session_id`, `agent_id` (absent means the parent), the due skill names. (unverified library claim)
- **Outputs**: the skills still pending.
- **Behavior**: the state lives in writable per-user storage: `$CLAUDE_PLUGIN_DATA` when set, else a private per-user directory under the system temp directory (mode 0700, owned by the current user). A selected location that is not writable is a failure. Reading state, choosing the pending skills, reading their bodies and saving state happen under one exclusive lock per `(session_id, agent_id)`, so two simultaneous first calls deliver a skill once in total. State is saved before anything is printed. State has no date pruning, so delivery does not repeat across midnight. Each subagent has its own set.

#### Feature: Context output
- **Description**: Print the pending skill bodies as PreToolUse context.
- **Inputs**: the pending skills.
- **Outputs**: one JSON object on stdout, or nothing.
- **Behavior**: the object is `{"hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": <text>}}`. Nothing else is set: permissions and tool inputs stay unchanged. Per skill the text holds this exact header, a blank line, then the body of `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` without its front matter, and sections are separated by a blank line (the front matter ends at the second `---` line, and the body is what follows its newline; a trailing newline of a body is dropped before the separator) (guess):

  ```text
  Guidance for this file type, from the strunk `{skill}` skill:
  ```

  `{skill}` is the skill name. The header makes no authority claim. If a pending skill cannot be read or the state cannot be saved, print nothing and save nothing, so every pending skill stays eligible on the next call.

### Capability: Run safely
Never harm a session.

#### Feature: Hook entry and opt-out
- **Description**: Read one event, deliver, exit 0.
- **Inputs**: one JSON event on stdin: `tool_name`, `session_id`, optional `agent_id`, `tool_input.file_path`. (unverified library claim)
- **Outputs**: exit code 0 always; diagnostics only on stderr.
- **Behavior**: runs for `Read`, `Edit`, `Write` and `MultiEdit` only. `STRUNK_NO_DELIVERY=1` prints nothing and is independent of `STRUNK_NO_DOCTRINE` (neither disables the other hook). Malformed stdin, a missing or non-string `session_id` or `file_path`, an unknown tool and an unmapped file print nothing. Any exception prints nothing on stdout. (unverified library claim)

### Capability: Gate and document
#### Feature: Release gate
- **Description**: The release gate runs the delivery tests and rejects a mapped skill with no file.
- **Inputs**: the shipped hook command from `hooks/hooks.json`, `skills/`.
- **Outputs**: a failing exit code on any violation.
- **Behavior**: `dev/tests/delivery.test.sh` reads the registered command from `hooks/hooks.json` and substitutes the repo root for `${CLAUDE_PLUGIN_ROOT}`, as `dev/tests/hooks.test.sh` does. It loads the hook file with `python3 -I`, lists every skill name in the map and the test extras (the module exposes the map as `SKILLS_BY_EXT` and `TEST_EXTRAS_BY_EXT`) (guess), and fails when `skills/<name>/SKILL.md` is missing for one.

#### Feature: User documentation
- **Description**: README, CHANGELOG and invariants say what ships.
- **Inputs**: the behavior above.
- **Outputs**: text.
- **Behavior**: the README hook paragraph states that file-type delivery is on by default, which tools and extensions it covers, that `STRUNK_NO_DELIVERY=1` turns it off, that each agent pays the context cost of the bodies once per skill, and that it is separate from the description triggers. `CHANGELOG.md` gets an `Added` entry under `[Unreleased]`. `docs/invariants.md` row 9 names the new hook and its test.

## Structural Decomposition

### Repository Structure

```
hooks/
├── hooks.json                 # Maps to: Hook entry and opt-out (registers PreToolUse)
└── deliver_rulings.py         # Maps to: all delivery features
dev/
├── bin/
│   └── release-checks         # Maps to: Release gate
└── tests/
    └── delivery.test.sh       # Maps to: Release gate, all behaviors
README.md                      # Maps to: User documentation
CHANGELOG.md                   # Maps to: User documentation
docs/
└── invariants.md              # Maps to: User documentation
```

### Module: Delivery hook
- **Location**: `hooks/deliver_rulings.py`
- **Maps to capability**: Map a file path to skills; Deliver once per agent; Run safely
- **Responsibility**: read one PreToolUse event and print the pending skill bodies once per agent.
- **Exports**: a script run as `python3 -I "${CLAUDE_PLUGIN_ROOT}/hooks/deliver_rulings.py"`; constants `SKILLS_BY_EXT`, `TEST_EXTRAS_BY_EXT`.
- **New symbols**: `deliver_rulings.py`, `SKILLS_BY_EXT`, `TEST_EXTRAS_BY_EXT`, `skills_for_path`, `is_test_path`, `main`

### Module: Hook registration
- **Location**: `hooks/hooks.json`
- **Maps to capability**: Run safely
- **Responsibility**: add a `PreToolUse` entry beside `SessionStart`, matcher `Read|Edit|Write|MultiEdit`, command `python3 -I "${CLAUDE_PLUGIN_ROOT}/hooks/deliver_rulings.py"`, `"timeout": 5`. The SessionStart entry stays byte-identical. (unverified library claim)
- **Exports**: none.

### Module: Delivery tests and gate
- **Location**: `dev/tests/delivery.test.sh`, `dev/bin/release-checks`
- **Maps to capability**: Gate and document
- **Responsibility**: test the shipped command against the Test Strategy; run it from the gate. `dev/bin/release-checks` gains one line `dev/tests/delivery.test.sh` after `dev/tests/hooks.test.sh`, and its header comment names the new test.
- **Exports**: none.

### Module: Documentation
- **Location**: `README.md`, `CHANGELOG.md`, `docs/invariants.md`
- **Maps to capability**: Gate and document
- **Responsibility**: describe the shipped behavior.
- **Exports**: none.

## Dependency Graph

### Foundation Layer (Phase 0)
- **Premise check**: no dependencies. Confirms `skills/shell-patterns/SKILL.md` carries the EXIT-trap correction before shell delivery is enabled.

### Core Layer (Phase 1)
- **Delivery hook**: Depends on [Premise check].
- **Hook registration**: Depends on [Delivery hook].

### Integration Layer (Phase 2)
- **Delivery tests and gate**: Depends on [Delivery hook, Hook registration].
- **Documentation**: Depends on [Hook registration].

## Implementation Phases

### Phase 0: Premise
**Goal**: Do not ship default delivery of an uncorrected shell skill.

**Tasks**:
- [ ] Premise: `skills/shell-patterns/SKILL.md` holds the bash 3.2 EXIT-trap correction (`finished=''`). Re-check at execution with `rg -c "finished=''" skills/shell-patterns/SKILL.md`. A count of 0, or a missing file, means: do not map `.sh` and `.bash`, remove them from the Feature text you implement, and report it (no deletion, no forcing) (no deps) - Acceptance: the count is 1 or more, or the report names the skip.

**Exit Criteria**: the shell mapping decision is recorded in the task result.

### Phase 1: Core
**Goal**: A working hook that is registered.

**Tasks**:
- [ ] Write `hooks/deliver_rulings.py` per the Functional Decomposition: extension map, test-path rule, lock-then-read-state-then-read-bodies-then-save-then-print, exit 0 on every path (depends on: Phase 0) - Acceptance: `dev/tests/delivery.test.sh` cases "map", "once" and "failure" pass.
- [ ] Add the `PreToolUse` entry to `hooks/hooks.json` (depends on: the hook task) - Acceptance: `jq -e '.hooks.PreToolUse[0].matcher == "Read|Edit|Write|MultiEdit"' hooks/hooks.json` exits 0, and `dev/bin/check-catalog` exits 0. (unverified library claim)

**Exit Criteria**: the registered command prints a Python section for a first `Edit` of `app.py`. (unverified library claim)

### Phase 2: Integration
**Goal**: Tests, gate and documentation.

**Tasks**:
- [ ] Write `dev/tests/delivery.test.sh` with the cases in Test Strategy, using the `check`, `contains`, `lacks` helpers and the command-from-`hooks.json` pattern of `dev/tests/hooks.test.sh` (depends on: Phase 1) - Acceptance: `dev/tests/delivery.test.sh` exits 0, and a hook that prints on every call makes the "once" case fail.
- [ ] Add `dev/tests/delivery.test.sh` to `dev/bin/release-checks` (depends on: the test task) - Acceptance: `rg -c "dev/tests/delivery.test.sh" dev/bin/release-checks` prints 2 or more (the header comment and the call).
- [ ] Update `README.md` (hook paragraph), add the `CHANGELOG.md` `Added` entry, update `docs/invariants.md` row 9 (depends on: Phase 1) - Acceptance: `rg -c "STRUNK_NO_DELIVERY" README.md CHANGELOG.md` finds both files, and `dev/bin/check-catalog` exits 0.

**Exit Criteria**: `dev/bin/release-checks` exits 0. The release itself is attended and is not a task of this PRD.

## Test Strategy

`dev/tests/delivery.test.sh` runs the shipped command from `hooks/hooks.json` with a temporary `CLAUDE_PLUGIN_DATA` and a temporary temp directory, and compares parsed `additionalContext` with the skill files. (unverified library claim)

### Critical Scenarios
- **map**: each of the four tools and each mapped extension gives the attributed bodies in order, including test extras and a non-test control. `tests/App.svelte` gets three sections. `contest/types.pyi` gets `python-patterns` only. Uppercase `APP.PY` matches. `tests\test_x.rs` gets `rust-patterns` and `rust-testing`. (unverified library claim)
- **once**: one session reads `app.py`, edits it twice, then writes `test_app.py`: `python-patterns`, empty, empty, then only `python-testing`. Two simultaneous first edits yield one copy in total.
- **agents**: two distinct `agent_id` values each edit `app.py` twice in the same session: each gets `python-patterns` first and empty second. A fresh parent session repeats it. (unverified library claim)
- **opt-out**: `STRUNK_NO_DELIVERY=1` gives empty stdout for every mapped extension. With only `STRUNK_NO_DOCTRINE=1` delivery still works. With only `STRUNK_NO_DELIVERY=1` the SessionStart command still prints the doctrine.
- **fail open**: malformed stdin, an empty object, a missing `session_id`, a missing or non-string `file_path`, an unknown tool and an unmapped file (`notes.md`, `app.ts`) exit 0 with empty stdout. Run once with `CLAUDE_PLUGIN_DATA` set and once without. (unverified library claim)
- **failure**: with a pending skill file missing in a multi-skill match (copy the plugin root, delete one `SKILL.md`), or an unwritable state location, the hook exits 0 with empty stdout. After the repair, the same session and path deliver every pending skill.
- **map-to-skills**: every skill name in `SKILLS_BY_EXT` and `TEST_EXTRAS_BY_EXT` has a `skills/<name>/SKILL.md`, and a map entry with no file fails the test (checked against a copy of the root with one skill removed).

## Risks

- **Prompt-injection register**: the model audits injected imperatives. Mitigation: the header is fixed and claims no authority; the test compares it byte for byte.
- **Payload shape drift** (`tool_input.file_path`, `additionalContext`): Mitigation: the tests feed the documented payload; fail open means drift costs delivery, never a tool call. (unverified library claim)
- **Context cost**: a first Svelte test file adds three skill bodies, and each agent pays separately. Mitigation: the README states it, and `STRUNK_NO_DELIVERY=1` turns it off.
- **Premise: `CLAUDE_PLUGIN_DATA` is set on the host**: the host reference lists it in the hook environment. Mitigation: the temp-directory fallback is tested, and an unwritable selected location prints nothing. (unverified library claim)
- **Owner migration (after release, outside this PRD)**: the private hook, its test and its `dispatch.py` route stay until the owner disables the private route and checks one attributed Python section on the first edit of a fresh session. The `CLAUDE_NESTED` review launcher needs `STRUNK_NO_DELIVERY=1` in its child sessions. (unverified library claim)
