# Discovery: Ship ruling delivery by file type in the plugin

## Classification
Depth: comprehensive | Date: 2026-12-29
Source: `idea.md` beside this file.

The new PreToolUse hook runs by default in users' sessions. The owner can retire a private hook after release. Q1 to Q3 record the agent's reversible choices.

## Problem
The plugin relies on the model to invoke a skill from its description unless the user requests it. `README.md` says firing is not guaranteed. The owner's private hook injects skill bodies for mapped files. [Assessment M12](../../../audit-results/evolution-assessment-2026-12-22.md) counted 7,760 audit lines as of 2026-12-22. The log includes failures, so that count cannot establish daily deliveries or model compliance.

The private hook hardcodes skill names, finds the plugin cache by a version glob and relies on a private test to catch renames. Shipping delivery with the skills gives public users the same mechanism and lets the owner retire about 2,460 private lines.

## Requirements

### Must have
- Deliver guidance through PreToolUse for `Read`, `Edit`, `Write` and `MultiEdit` when the host sends `tool_input.file_path`. Match the final extension case-insensitively.
- Use this v1 map. Test paths add to the normal set.
  - `.py`, `.pyi`: `python-patterns`; on a test path also `python-testing`.
  - `.rs`: `rust-patterns`; on a test path also `rust-testing`.
  - `.sh`, `.bash`: `shell-patterns`.
  - `.svelte`: `frontend-patterns`, `web-patterns`.
  - `.css`, `.html`, `.vue`: `web-patterns`.
  - Test paths for the four mapped web extensions also get `e2e-testing`. Shell has no extra skill.
  - `web-security`, `web-performance`, `apply-design-system`, `check-python-compat` and the three overengineering skills are not delivered by file type. The model loads them by description.
- Use the private hook's test rules for mapped files. Match a directory named `test` or `tests` with either path separator, or a filename matching `test_*.py`, `*_test.py` or `*_test.rs`. For example, `tests/types.pyi` qualifies and `contest/types.pyi` does not.
- Deliver each skill once per `(session_id, agent_id)`, even across tools or simultaneous calls. An absent `agent_id` identifies the parent. Each subagent has its own set. Send only skills still due.
- Return context only. Set `hookSpecificOutput.hookEventName` to `PreToolUse`. In `hookSpecificOutput.additionalContext`, give each skill its own header, a blank line and its verbatim body without front matter. Separate sections with a blank line. Substitute the skill name in this exact header and add no authority claim.

  ```text
  Guidance for this file type, from the strunk `{skill}` skill:
  ```

- Default on. Opt-out: `STRUNK_NO_DELIVERY=1`. It is a separate variable from `STRUNK_NO_DOCTRINE`.
- Fail open (invariant 9). Exit 0, send diagnostics only to stderr and leave permissions and tool inputs unchanged.
- Keep delivery state in writable per-user storage. If a pending skill cannot be read or state cannot be saved, emit nothing and leave all pending skills eligible for retry.
- The release gate must test the shipped hook against the Success Criteria and reject any mapped skill without a `skills/<name>/SKILL.md`.
- Explain default delivery, file coverage, opt-out and context cost in the README. Distinguish the hook from the existing description triggers.

### Nice to have
- After v1, consider the private hook's web evidence check for `.ts`, `.tsx` and `.jsx` files in `routes/`, `components/` or a web framework project.

### Out of scope
- Other hosts: a hook has no portable carrier there; they get the skills only. The `agent-plugins` port plan is separate.
- Editing the skill text. Size reductions belong to their own PRD.
- Audit logging and telemetry.
- All unmapped extensions, including `.ts`, `.tsx`, `.jsx`, `.md` and config files outside the map.
- Private hook removal and launcher changes in the owner's environment (see Owner migration).

## Constraints
- `python3 -I`, fail open, ASCII doctrine at most 600 bytes (invariant 9). The new hook does not touch `doctrine.txt`.
- A skill must not rely on the hook (invariant 4): the skill text stays complete without delivery.
- Master is live (invariant 7): commit the hook only when a release follows in the same sitting, with the gate green. The release is attended (invariant 8).
- Keep one delivery map. Read bodies from `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` without a version glob or private dependencies.
- Update `CHANGELOG.md` in the hook commit (invariant 6).

## Codebase Context
- **Relevant code**: `hooks/hooks.json` (SessionStart only), `hooks/inject_doctrine.py` (pattern: `STRUNK_NO_DOCTRINE`, `pathlib`, broad `except`, exit 0), `hooks/doctrine.txt`.
- **Private hook**: `~/.claude/hooks/strunk-ruling-inject.py`. Maps in `_SKILLS_BY_EXT`, `_TEST_SKILLS_BY_EXT`; test-path detection in `is_test_file_path`; throttle in `_deliver` with a file lock and a store under `~/.claude/cache/strunk-inject/`; skips when `CLAUDE_NESTED` is set; imports `_common` (to drop).
- **Conventions**: bash tests with `check`/`contains`/`lacks` helpers that read the shipped hook command from `hooks.json` (`dev/tests/hooks.test.sh`); gate in `dev/bin/release-checks`; catalog copies compared by `dev/bin/check-catalog`.
- **Integration points**: `hooks/hooks.json`, `dev/bin/check-catalog` (it compares the hook file with the repo), `dev/bin/release-checks`, `README.md` (hook paragraph, line 31), `CHANGELOG.md`, `docs/invariants.md` (row 9 text).
- **Prior PRDs**: 00017 fixed the Svelte contradiction and 00016 covered testing rulings. At `9feb4a8`, `skills/shell-patterns/SKILL.md` already exists. Keep the [roadmap order](../../../audit-results/evolution-roadmap-2026-12-22.md). Verify the 00023 v2 EXIT trap correction before enabling default shell delivery.

## Approach
- **Chosen**: register `python3 -I "${CLAUDE_PLUGIN_ROOT}/hooks/deliver_rulings.py"` in `hooks/hooks.json` alongside SessionStart. Match the four file tools. Read one JSON event from stdin and resolve skills from the plugin root.
- **State**: [Claude Code's plugin reference](https://code.claude.com/docs/en/plugins/manifest-reference#where-each-variable-resolves) lists `CLAUDE_PLUGIN_DATA` in the hook environment. Use it when set. Use a private per-user temp directory only when absent. An unwritable selected location is a failure.
- **Tests**: run the registered command from `dev/tests/delivery.test.sh` or `dev/tests/hooks.test.sh` through `dev/bin/release-checks`. Check map targets there or in `dev/bin/check-catalog`, which currently checks hook script paths.
- **Why**: the file path is available at tool time. [Claude Code reads the context on its next model request](https://code.claude.com/docs/en/hooks#add-context-for-claude). The hook cannot guide an edit the model already composed.
- **Rejected alternatives**:
  - Strengthen skill descriptions only: the model still decides whether to load a skill.
  - Fold delivery into the SessionStart doctrine hook: it cannot know which file types a session will touch, so it must send everything (about 40 KB) at start.
  - Opt-in only: public users would still rely on model selection until they configure the plugin (Q1).
  - Port the private hook whole (audit log, `.ts` web gate, `_common`): drags in private dependencies and about 400 lines for features v1 does not need.

## Success Criteria
- Exercise each tool and mapped extension. Compare the parsed context with the attributed bodies, including test extras and a non-test control. A fresh `tests/App.svelte` gets all three sections.
- In one session, read `app.py`, edit it twice, then write `test_app.py`. Expect `python-patterns`, two empty results, then only `python-testing`. Two concurrent first edits yield one copy in total.
- In the same session, have two distinct subagents each edit `app.py` twice. Repeat in a fresh parent session. Each gets `python-patterns` on its first edit and empty stdout on its second.
- `STRUNK_NO_DELIVERY=1` yields empty stdout for every mapped extension. With only `STRUNK_NO_DOCTRINE=1`, delivery still works. Disabling delivery alone leaves SessionStart unchanged.
- Malformed stdin, missing session or path, unknown tools and unmapped files exit 0 with empty stdout. Test both storage locations. With a missing pending skill in a multi-skill match or an unwritable selected location, expect the same result. Repair it and retry with the same key. All pending skills must arrive.
- `dev/bin/release-checks` is green, including the map-to-skills check.

## Owner migration (after release, outside the PRD)
Disable the private route and verify the installed plugin before retiring the private hook, its test and the `dispatch.py` route. In a fresh session, make an edit the first Python access. Check the next model request for one attributed Python section. A repeat edit must add none. Check the dispatch and handler parity tests that reference the route. Preserve the `CLAUDE_NESTED` review launcher's suppression with `STRUNK_NO_DELIVERY=1` in those child sessions.

## Risks
- **Overlap and lost coverage**: the private `dispatch.py` route omits `Read` and its hook omits shell. It sends extra web skills and conditionally covers TypeScript and JSX. Running both can duplicate shared skills. After migration, the narrower web coverage in Q2 and Q5 applies.
- **Prompt-injection register**: the model audits injected imperatives. Mitigation: reuse the proven attribution line verbatim, with no authority claim.
- **Context cost**: at `9feb4a8`, a first Svelte file adds 5,672 UTF-8 bytes, or 9,321 under `tests/` with `e2e-testing`. These examples include headers and separators and exclude JSON framing. Measure again for the README as bodies change. Each agent pays separately.
- **Payload shape drift** (`tool_input.file_path`, `additionalContext`): Mitigation: a test that feeds the documented payload; fail open means a drift costs delivery, never a tool call.
- **Private hook differences**: its daily pruning can repeat delivery across midnight and it prints before saving state. Test the same session across a date change and a failed save against the v1 criteria.

## Open Questions
None for v1. Verify the documented plugin environment on the installed host during implementation.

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

### Review 2026-12-29

- Test paths: defined directory and filename rules and additive web coverage. Decided by the reviewer. Why: the private classifier disappears at migration. Other options: list example paths only, retain a reference to the private tests.
- Once per skill: specified parent, subagent, session, concurrent and cross-tool cases. Decided by the reviewer. Why: two edits alone cannot detect suppression of later test skills or other agents. Other options: use a key table, replay a session trace.
- Context: preserved the literal per-skill header and defined the next-request delivery check. Decided by the reviewer. Why: the current tool input already exists when PreToolUse runs. Other options: include a JSON example, specify a captured output fixture.
- Storage and retry: closed Q4 from the host reference and kept empty stdout on failure. Decided by the reviewer. Why: falling back on a failed write or printing first breaks the failure criterion. Other options: add a state outcome table, give separate acceptance cases for each backend.
- Private retirement: kept the one-copy check in the owner's post-release migration. Decided by the reviewer. Why: the PRD excludes private edits and the two routes differ. Other options: put migration in Risks, link a separate release checklist.
- Audit evidence: cited M12 as a count of log lines and removed the skill count. Decided by the reviewer. Why: the hook records failures and its map names ten distinct skills at review time. Other options: link M12 alone, include a dated map inventory.
- Requirement boundaries: moved command and test placement to Approach and release rules to Constraints. Decided by the reviewer. Why: the gate checks behavior whichever test file holds it. Other options: group implementation notes under Codebase Context, leave placement to design.
- V1 scope: retained the closed map and deferred the web evidence check per Q5. Decided by the reviewer. Why: reopening unmapped extensions in the PRD contradicts the v1 list. Other options: add negative fixtures for each excluded extension, list future candidates separately.
- Context cost: replaced the 6 KB ceiling with measured examples. Decided by the reviewer. Why: a Svelte test adds a third skill. Other options: report a full size table, require release-time measurement only.
- Shell dependency: kept the roadmap order and identified the EXIT trap correction. Decided by the reviewer. Why: the shell skill already exists. Other options: link the backlog review alone, name the prerequisite in Constraints.
