# Project Capsule: claude-strunk

Generated: 2026-12-22 (full catchup 2026-12-29)

## Key Invariants

- The rules are in `AGENTS.md`; their status (check or gap) is in `docs/invariants.md`. This capsule holds only what those two files do not.
- Past defects often came from checking only one copy of a fact. The gate now checks the catalog and selected skill examples. Test each example against its own sentence so a second occurrence cannot mask a deletion.
- Master is the install channel. The central marketplace entry has a URL and no tag, and its validator refuses a pin. A push to master reaches new installers under the old version label.
- The repo is not docs-only any more: `hooks/`, `dev/bin/` and `dev/tests/` hold code and tests. A change there needs a test.
- Skills are model-invoked; firing is not guaranteed. There are no `commands/`.

## Architecture Decisions

- One gate script (`dev/bin/release-checks`) serves the release and CI. Since PRD 00019 it also runs the hook and ruling tests.
- `dev/bin/release` is a shim over `../claude-plugins/scripts/release-plugin`. Order of pushes: plugin, tag, marketplace. The GitHub Release step exists there since 2026-12-14, one hour after v0.3.0, so v0.3.0 has no GitHub Release (backfill: step 3 of the plan in `buvis/claude-plugins`).
- The compat probes run on uv-managed interpreters only (`UV_PYTHON_PREFERENCE=only-managed`): a system Python with setuptools makes `distutils` importable.
- The doctrine is on by default with the opt-out `STRUNK_NO_DOCTRINE=1`. The hook fails open, so a skill must not rely on it.
- `ground_prd.py` reads a backticked CamelCase or snake_case word on a line with a citation as a symbol that must be at the cited lines. Keep such words out of backticks in a PRD's Problem paragraph, or put new text in a fenced block.

## Component Boundaries

- `skills/` (15 skills) is the product. `hooks/` is the only code that runs in a user's session.
- Consumers outside the repo, none with a contract:
  - `~/.claude/hooks/strunk-ruling-inject.py` injects the skill bodies by file extension (7,760 deliveries by 2026-12-22). It names 11 skills and reads the plugin cache.
  - `buvis/agent-skills` holds 11 compatibility copies for other hosts. Four are stale.
  - `buvis/claude-plugins` holds the marketplace entry and the shared release script.

## Active Work

### Batches 202612291441, 202612291442 and 202612292112
- [x] 00018-harden-overengineering-skills-v2.md (1 cycle)
- [x] 00023-add-shell-patterns-skill-v2.md (2 cycles, EXIT status and cleanup, triage 00028 through 00030)
- [x] [00021-probe-python-rulings-v2.md](../prds/done/00021-probe-python-rulings-v2.md) (2 cycles)

The shell PRD was authorized on `feature/00023-add-shell-patterns-skill`. See its build checks and second review.

The [probe report](../reviews/00021-probe-python-rulings-v2-build.md) lists the rulings and checks. For a clean run, deactivate any virtual environment and unset `PYTEST_DISABLE_PLUGIN_AUTOLOAD`. See [cycle 2, R3 and R4](../reviews/00021-probe-python-rulings-v2-review-2.md#decisions). Release stays attended.

- [ ] 00015-probe-compat-table-rows-v1.md
- [ ] 00025-pin-central-install-to-release-tag-v1.md
- [ ] 00026-ship-ruling-delivery-hook-v1.md
- [ ] 00032-probe-compat-alternatives-v1.md

The harvest scan finds candidates. Read the surrounding lines to distinguish shortcuts from quoted examples and release headers.

The [cycle 1 review](../reviews/00018-harden-overengineering-skills-v2-review-1.md) records the test sweep and the actual reviewers. This interactive run has no loop metrics. Kiro ran Claude Opus 5.5 at high effort for the report's Fable slot.

Check the saved lane against completed work on re-entry. Phase 0 once reset a full review to fast-track for 00016. See the [backlog review](../audit-results/backlog-review-2026-12-27.md) and [roadmap](../audit-results/evolution-roadmap-2026-12-22.md) for scope and release order.

## Related context

Repo and portfolio returned the same v1 reviews in the 00018 and 00023 checkouts.

- Review 1 line 19 (0.0164 and 0.0161) identifies the original review.
- Review 2 line 19 (0.0159 and 0.0156) identifies the rework review.
- Review 2 line 30 (0.0154) names the reviewed PRD.

Topic was “00023 add shell patterns skill Correct the shell-patterns EXIT trap”. Portfolio stale/dead counts were memory 21/0, transcripts 1/28110, findings 0/0, PRDs 5/1111, discovery 0/0, code 191/718 and decisions 0/0. Harvest could not parse records without frontmatter, including the build notes, triage and scratch task review.

## GitHub State

- 2026-12-29 22:08 CET. No open issues, pull requests or GitHub Releases. Active remote branches were master and the feature branches for 00018, 00021 and 00023.
- Lint and CodeQL passed on master. Commit 3fef7b2 fixed the ShellCheck SC2016 failure from 9567ff0.
Repo and portfolio returned the same hits for "00018 harden overengineering skills Correct the harvest-debt scan and ledger rules".

- 00018 v1 review 1, line 18 (0.0164, worktree 0.0161) and line 29 (0.0156) cover the first scan changes.
- 00018 v1 review 2, line 30 (0.0159, worktree 0.0154) identifies the false ledger rule and missed markers.
- Portfolio stale/dead counts were memory 21/0, transcripts 1/28110, findings 0/0, PRDs 5/1093 and code 187/718. Harvest could not parse the empty 00017 audit or the 202612130934 triage without frontmatter.

## GitHub State

- 2026-12-29: 0 open issues, 0 open PRs, master and the 00021 branch active on origin. Lint and CodeQL passed on master. No GitHub Release.
- Master is not protected.

## Project Health

- Healthy and small. No Critical finding in the assessment; 2 High (wrong rulings with no check; stale copies in another repo).
- Process cost is high for the size: 51 of 111 commits in 12 months touch only `docs/dev/project-management/`, and each PRD of the last batch hit the rework cap. Cause in this repo: facts had no probe, so reviewers could not agree. The new PRDs bind each fact to a probe or an exact text.

## Project Memories

- [[use-release-script]]: release with `dev/bin/release`; never a manual version bump.
- [[docs-only-coverage-gate]]: the "n/a" coverage convention applies only to a diff that touches markdown alone.
