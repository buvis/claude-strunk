# Project Capsule: claude-strunk

Generated: 2026-12-22 (full catchup 2026-12-29, 22:08 CET)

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

### Batch 202612292112
- [x] 00023-add-shell-patterns-skill-v2.md (2 cycles, EXIT status and cleanup, triage 00028 through 00030)
- [ ] 00018-harden-overengineering-skills-v2.md (harvest scan and ledger, triage 00025 through 00027)
- [ ] 00021-probe-python-rulings-v2.md (whole-line guards and current Python facts)

The owner authorized only PRD 00023 v2 on `feature/00023-add-shell-patterns-skill`. Do not merge or release. See the [build checks](../reviews/00023-add-shell-patterns-skill-v2-build.md) and [second review](../reviews/00023-add-shell-patterns-skill-v2-review-2.md). In the [batch report](../autopilot/reports/202612292112-report.md), `fable` identifies Eve's slot. Kiro ran Claude Opus 5.5 at high effort in that slot. PRD 00021 edits the Python section of the same test file in another worktree. Locate the shell section by name.

### Batch 202612241334 and recovery on 2026-12-27
- [x] 00016-fix-testing-rulings-v1.md (1 cycle)
- [x] 00017-fix-web-rulings-v1.md (1 cycle, lane: solo/no_production_code)
- [x] 00019-harden-release-gate-v1.md (1 cycle)
- [x] 00020-add-catalog-check-v1.md (1 cycle)
- [x] 00022-add-scheduled-run-and-freshness-v1.md (1 cycle, lane: full/uncardable; ui lens failed, fable lens lost)
- [x] 00024-trim-textbook-rulings-v1.md (1 cycle, lane: solo; one MEDIUM deferred)

Observations: lane classification is not sticky across re-entry — `autopilot enter`'s frontmatter normalization re-derives `lane`/`lane_effective` from the PRD text on every Phase 0 pass, which overwrote 00016's `full`/`uncardable` fallback (set after the fast-track card renderer found it uncardable) back to `fast-track`/`card_sized` mid-review, after tasks 1-8 had already run in the full lane and cycle 1 had converged with tasks 7-8 queued for the Tail sweep. Restored `lane_effective`/`lane_reason` by hand before resuming; a PRD re-entered mid-build after this reclassification should be checked against its actual task/review state before trusting the lane the entry step reports. The v2 backlog supersedes the stalled v1 specs. See `audit-results/backlog-review-2026-12-27.md`. Triage 00031 closed with the locale inversion proof. `dev/bin/check-catalog` now runs in the release gate: a new skill needs its README row and matching phrases. Order and release points: `docs/dev/project-management/audit-results/evolution-roadmap-2026-12-22.md`.
- Intake: 00015 (probe every compat row, deferred), 00025 (install channel, owner decision), 00026 (ship ruling delivery, owner decision).
- Done since the last capsule: batch 202612130934 (PRDs 00003, 00004, 00007, 00009), its triage, v0.3.0 (2026-12-14), the cutover from ponytail (2026-12-22).

## Related context

Repo and portfolio returned the same v1 reviews in the 00018 and 00023 checkouts.

- Review 1 line 19 (0.0164 and 0.0161) identifies the original review.
- Review 2 line 19 (0.0159 and 0.0156) identifies the rework review.
- Review 2 line 30 (0.0154) names the reviewed PRD.

Topic was “00023 add shell patterns skill Correct the shell-patterns EXIT trap”. Portfolio stale/dead counts were memory 21/0, transcripts 1/28110, findings 0/0, PRDs 5/1111, discovery 0/0, code 191/718 and decisions 0/0. Harvest could not parse records without frontmatter, including the build notes, triage and scratch task review.

## GitHub State

- 2026-12-29 22:08 CET. No open issues, pull requests or GitHub Releases. Active remote branches were master and the feature branches for 00018, 00021 and 00023.
- Lint and CodeQL passed on master. Commit 3fef7b2 fixed the ShellCheck SC2016 failure from 9567ff0.

## Project Health

- Healthy and small. No Critical finding in the assessment; 2 High (wrong rulings with no check; stale copies in another repo).
- Process cost is high for the size: 51 of 111 commits in 12 months touch only `docs/dev/project-management/`, and each PRD of the last batch hit the rework cap. Cause in this repo: facts had no probe, so reviewers could not agree. The new PRDs bind each fact to a probe or an exact text.

## Project Memories

- [[use-release-script]]: release with `dev/bin/release`; never a manual version bump.
- [[docs-only-coverage-gate]]: the "n/a" coverage convention applies only to a diff that touches markdown alone.
