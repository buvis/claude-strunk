# strunk - agent instructions

## Goal

strunk is the one released home of the owner's coding rulings (inferred 2026-12-22; edit it here):

1. Short "pick a side" skills for Python, Rust, shell and the web. A skill holds only rulings that a model gets wrong without help.
2. An always-on build-minimalism doctrine (`hooks/doctrine.txt`) with three over-engineering tools.

A wrong ruling is the worst defect of this product: a model follows it.

## Layout

- `skills/<name>/SKILL.md`: the product. One file for each skill.
- `hooks/`: the SessionStart doctrine hook and the PreToolUse ruling-delivery hook. They are the only code that runs in a user's session.
- `dev/bin/`: the gate (`release-checks`) and its checks. `dev/tests/`: their tests.
- `docs/dev/project-management/`: PRDs, reviews, audits. The ordering authority for open work is the newest `audit-results/evolution-roadmap-*.md`.

The repo has executable code and tests. A change to `hooks/`, `dev/bin/` or `dev/tests/` needs a test, and is not "docs only".

## Invariants

Status of each (holds, or gap with its PRD): `docs/invariants.md`.

1. **A fact has a check.** A ruling that states a fact about a tool or a language gets a probe in the same commit (`dev/tests/rulings.test.sh`, or `dev/bin/verify_compat_probes.py` for the compat table). If no probe can reach it, the skill carries a `facts checked` date. Do not write a version, a default or a flag name from memory: run it.
2. **A fact has one home.** If you must copy it (README table, manifest descriptions), a check in `dev/bin/release-checks` compares the copies.
3. **Skills do not contradict each other or the doctrine.** For Svelte, `frontend-patterns` wins over `web-patterns`.
4. **A skill does not rely on the hook.** The hook fails open, so a safety limit must be in the skill text too.
5. **Nothing is thinned by judgement.** A PRD that deletes or rewords rulings names each line and its reason.
6. **The CHANGELOG entry is in the commit of the change.** It describes the change, not the state of the world, and it makes no claim of completeness.
7. **Master is live.** A new install takes the head of master. Commit a change to `skills/`, `hooks/` or `.claude-plugin/` only when the release follows in the same sitting, and never leave master with a failing gate.
8. **The release is attended.** `dev/bin/release [patch|minor|major]` only; never a manual version bump; never inside an unattended loop.
9. **Hooks are Python, run with `python3 -I`, and fail open.** `hooks/doctrine.txt` stays ASCII and at most 600 bytes.

## Add or rename a skill

1. `skills/<name>/SKILL.md`: `name:` equals the directory; the description starts with "Use when" and has at most 250 characters.
2. A probe for each fact (invariant 1).
3. A row in the README skill table. Each quoted phrase in the row is in the description.
4. A CHANGELOG entry under `[Unreleased]`.
5. Run `dev/bin/release-checks`.
6. A rename breaks `strunk:<name>` for users and the owner's private delivery hook (`~/.claude/hooks/strunk-ruling-inject.py`), and other skills name their siblings in prose. Search for the old name: `rg -n "<old-name>" skills README.md dev`.

## Recurring work

- October 2027: Python 3.11 (the floor of the compat table) reaches its end of life, and Python 3.16 is due. Raise the floor and extend `versions` in `dev/bin/verify-compat`. Trigger: `dev/bin/verify-compat` warns from 90 days before 2027-10-31 and fails after it.
- More than 365 days after the date of a skill's `facts checked` stamp: `dev/bin/lint-skills` fails. Re-check the skill's facts, then move the date.
- A major release of pytest, pytest-asyncio, Playwright or Svelte: re-check the skill that names it.
