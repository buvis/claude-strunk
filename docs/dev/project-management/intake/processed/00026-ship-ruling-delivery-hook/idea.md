# Ship delivery of rulings by file type in the plugin

Status: processed, specced as PRD 00026. Recorded 2026-12-22.

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, finding M12 and "Top 3 wins for the user", win 2.

## Idea

The plugin relies on the model to invoke a skill from its description, and `README.md` says that firing is not guaranteed. The owner does not rely on it: a private hook, `~/.claude/hooks/strunk-ruling-inject.py` (441 lines, with a test file of about 2,000 lines), injects the skill bodies when a tool touches a file with a mapped extension, once for each session and skill. Its audit log held 7,760 deliveries on 2026-12-22. A sample of 30 Skill-tool calls in this project's transcripts held none for a strunk skill (a weak sample: this repo has no Python or Rust product code).

So the owner gets the rulings each time, and a public user gets them when the model chooses. The private hook also depends on this repo with no contract: it names 11 skills, finds the plugin cache by a version glob, and needs its own test to catch a renamed skill.

Wanted: the plugin ships the delivery. Then the private hook, its test and its route in `dispatch.py` can go (about 2,460 lines).

## Decisions for the person

1. Default on or off for public users. The doctrine is already on by default; this adds up to about 13 KB of text on one Svelte file edit.
2. Which skills go to which extensions. The private map sends four web skills on each `.css` edit. The assessment found that two of them contradict each other for Svelte (PRD 00017 fixes the text).
3. The opt-out, and whether it shares `STRUNK_NO_DOCTRINE` or gets its own variable.

## Notes

- The private hook imports a shared module (`_common`) and writes its store and audit log under `~/.claude/cache/strunk-inject/`. A port must drop the import and choose a data path that a plugin may write.
- It is a PreToolUse hook. The plugin has only a SessionStart hook today (`hooks/hooks.json`).
- The private hook does not map `.sh` files. PRD 00023 adds a shell skill.
- The `agent-plugins` monorepo plan (held in `buvis/claude-plugins`) names strunk as a port candidate. A hook has no portable carrier on other hosts: they would get the skills only.
- Next step: `/elicit-requirements` on this item, then a PRD.
