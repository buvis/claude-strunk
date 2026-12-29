# Discovery: Ship ruling delivery by file type in the plugin

## Classification
Depth: comprehensive | Date: 2026-12-29
Source: `idea.md` beside this file.

Rationale: a new hook type (PreToolUse) in the only code that runs in a user's session, a default that changes what every user sees, and a cross-repo removal. Three decisions in the idea were decided by the agent under the standing gate-1 rule (see the Discovery Log); none is irreversible.

## Problem
The plugin relies on the model to invoke a skill from its description. `README.md` says firing is not guaranteed. The owner does not rely on it: the private hook `~/.claude/hooks/strunk-ruling-inject.py` (441 lines, about 2,000 lines of tests) injects skill bodies when a tool touches a file with a mapped extension. It made 7,760 deliveries on 2026-12-22. Public users get the rulings only when the model chooses to load them. The private hook also depends on this repo without a contract: it names 11 skills, finds the plugin cache by a version glob, and only its own test catches a renamed skill. The plugin should ship the delivery, so that the private hook, its test and its `dispatch.py` route (about 2,460 lines) can go.

## Requirements

### Must have
- A PreToolUse hook in `hooks/hooks.json`, run as `python3 -I "${CLAUDE_PLUGIN_ROOT}/hooks/<file>.py"`, next to the SessionStart hook (invariant 9).
- Triggers: the tools `Read`, `Edit`, `Write`, `MultiEdit`, with the target taken from `tool_input.file_path`.
- Extension map, one home in the hook (the skill bodies are read from `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md`, never copied):
  - `.py`, `.pyi`: `python-patterns`; on a test path also `python-testing`.
  - `.rs`: `rust-patterns`; on a test path also `rust-testing`.
  - `.sh`, `.bash`: `shell-patterns`.
  - `.svelte`: `frontend-patterns`, `web-patterns`.
  - `.css`, `.html`, `.vue`: `web-patterns`.
  - Test paths for web files: `e2e-testing`.
  - `web-security`, `web-performance`, `apply-design-system`, `check-python-compat` and the three overengineering skills are not delivered by file type. The model loads them by description.
- Delivery once for each (session_id, agent_id, skill). Subagents share the parent `session_id`, so the key includes `agent_id`.
- Output is `hookSpecificOutput.additionalContext`: the skill body without front matter, under one fixed attribution line. Copy the proven line from the private hook verbatim; add no authority claim.
- Default on. Opt-out: `STRUNK_NO_DELIVERY=1`. It is a separate variable from `STRUNK_NO_DOCTRINE`.
- Fail open (invariant 9): exit 0 on every path, diagnostics to stderr, never block a tool call.
- Dedupe state lives where a plugin may write (`${CLAUDE_PLUGIN_DATA}` if it exists, else a per-user temp dir). No audit log in v1.
- Tests in `dev/tests/` (a new `delivery.test.sh`, or an extension of `hooks.test.sh`), run by `dev/bin/release-checks`: each mapped extension, test-path extras, once-only delivery, subagent key, opt-out, malformed stdin, missing skill file, fail open.
- A check that every skill name in the map has a `skills/<name>/SKILL.md` (invariant 2), in `dev/bin/check-catalog` or the new test.
- README and CHANGELOG updated: the README says that the plugin now delivers rulings by file type, how to opt out, and the size cost.

### Nice to have
- Web evidence gate for `.ts`, `.tsx`, `.jsx` (a `routes/` or `components/` segment, or a web framework in the nearest `package.json`), as in the private hook. Left out of v1; see Open Questions.

### Out of scope
- Other hosts: a hook has no portable carrier there; they get the skills only. The `agent-plugins` port plan is separate.
- Editing the skill text. Size reductions belong to their own PRD.
- The audit log and the 7,760-delivery telemetry.
- Removing the private hook (see Success Criteria for the owner step; it lives in `~/.claude`, not in this repo).

## Constraints
- `python3 -I`, fail open, ASCII doctrine at most 600 bytes (invariant 9). The new hook does not touch `doctrine.txt`.
- A skill must not rely on the hook (invariant 4): the skill text stays complete without delivery.
- Master is live (invariant 7): commit the hook only when a release follows in the same sitting, with the gate green. The release is attended (invariant 8).
- Size: `.svelte` delivers `frontend-patterns` plus `web-patterns` (2,390 + 3,661 bytes, about 6 KB). The old web bundle was about 13 KB. The largest single skill is `rust-patterns` (4,561 bytes).
- No version glob: the plugin root is given by `${CLAUDE_PLUGIN_ROOT}`.

## Codebase Context
- **Relevant code**: `hooks/hooks.json` (SessionStart only), `hooks/inject_doctrine.py` (pattern: `STRUNK_NO_DOCTRINE`, `pathlib`, broad `except`, exit 0), `hooks/doctrine.txt`.
- **Private hook**: `~/.claude/hooks/strunk-ruling-inject.py`. Maps in `_SKILLS_BY_EXT`, `_TEST_SKILLS_BY_EXT`; test-path detection in `is_test_file_path`; throttle in `_deliver` with a file lock and a store under `~/.claude/cache/strunk-inject/`; skips when `CLAUDE_NESTED` is set; imports `_common` (to drop).
- **Conventions**: bash tests with `check`/`contains`/`lacks` helpers that read the shipped hook command from `hooks.json` (`dev/tests/hooks.test.sh`); gate in `dev/bin/release-checks`; catalog copies compared by `dev/bin/check-catalog`.
- **Integration points**: `hooks/hooks.json`, `dev/bin/check-catalog` (it compares the hook file with the repo), `dev/bin/release-checks`, `README.md` (hook paragraph, line 31), `CHANGELOG.md`, `docs/invariants.md` (row 9 text).
- **Prior PRDs**: 00017 (Svelte web contradiction) and 00016 (testing rulings) are done, so the contradiction that made the private web bundle risky is fixed. 00023 (shell skill) is in the backlog; this PRD depends on it for `.sh`.

## Approach
- **Chosen**: a second Python hook, `hooks/deliver_rulings.py`, registered as PreToolUse with a matcher for the four file tools. It reads one JSON payload from stdin, maps the extension, reads the skill files from the plugin root, and prints the `additionalContext` JSON once per key.
- **Why**: it repeats the proven mechanism with the smallest surface, uses the same fail-open pattern as the doctrine hook, and replaces about 2,460 private lines with a smaller shipped file.
- **Rejected alternatives**:
  - Strengthen skill descriptions only: the README already says firing is not guaranteed, and the owner's 7,760 deliveries show that descriptions are not enough.
  - Fold delivery into the SessionStart doctrine hook: it cannot know which file types a session will touch, so it must send everything (about 40 KB) at start.
  - Opt-in, off by default: the doctrine is on by default and the owner's measured value comes from default delivery; opt-in leaves public users where they are.
  - Port the private hook whole (audit log, `.ts` web gate, `_common`): drags in private dependencies and about 400 lines for features v1 does not need.

## Success Criteria
- A fresh session that edits a `.py` file receives `python-patterns` once, and a second edit receives nothing more (test).
- `STRUNK_NO_DELIVERY=1` yields empty output for every mapped extension (test).
- Malformed stdin, an unknown tool, a missing skill file and an unwritable state path all exit 0 with no output (test).
- `dev/bin/release-checks` is green, including the map-to-skills check.
- After the release, the owner removes the private hook, its test and the `dispatch.py` route, and a session shows one delivery, not two. Until then both hooks deliver the same text (a harmless duplicate).

## Risks
- **Duplicate delivery during the overlap with the private hook**: the owner removes the private hook in the release sitting. The duplicate costs tokens only.
- **Prompt-injection register**: the model audits injected imperatives. Mitigation: reuse the proven attribution line verbatim, with no authority claim.
- **Token cost for public users on a default**: at most about 6 KB per skill pair, once per session and agent. The opt-out is documented in the README.
- **Payload shape drift** (`tool_input.file_path`, `additionalContext`): Mitigation: a test that feeds the documented payload; fail open means a drift costs delivery, never a tool call.
- **`${CLAUDE_PLUGIN_DATA}` may not exist**: Mitigation: fall back to a temp dir; verify at implementation (invariant 1).

## Open Questions
- Does Claude Code set `${CLAUDE_PLUGIN_DATA}` for plugin hooks? Probe it in the PRD's first task. If not, the temp-dir fallback becomes the only path.
- `.ts`, `.tsx`, `.jsx` are not mapped in v1, so Svelte projects whose files are mostly `.ts` get no delivery on them. Decide in the PRD whether the web evidence gate is worth its lines; the agent's default is no.
- Does `.md`/other config need any mapping? The agent's default is no.

## Discovery Log

### Q1: Default on or off for public users?
**Answer** (decided by the agent, gate 1; undo: change the default in one line): On. The doctrine is already on by default, and delivery is the point of the idea. The text cost is lower than the idea's 13 KB because the web map is narrowed (Q2).

### Q2: Which skills go to which extensions?
**Answer** (decided by the agent; undo: edit the map): one pattern skill for each language; test paths add the testing skill; Svelte adds `frontend-patterns`. `web-security`, `web-performance` and `apply-design-system` stay model-invoked: they are situational, and four skills on each `.css` edit was the 13 KB cost. PRD 00017 is done, so the Svelte contradiction no longer applies.

### Q3: Opt-out variable?
**Answer** (decided by the agent; undo: alias in code): own variable `STRUNK_NO_DELIVERY=1`. A user who drops the always-on doctrine may still want rulings, and the reverse.

### Q4: State path and plugin root?
**Answer** (inferred from the brownfield scan): skills are read from `${CLAUDE_PLUGIN_ROOT}/skills`, so no version glob. The store path is an open question to probe.

### Q5: Audit log and `.ts` web gate?
**Answer** (decided by the agent, Gate 3 trimming): both out of v1. The log is telemetry nobody asked a public user to have; the gate is carried as an open question.
