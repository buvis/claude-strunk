# Project Capsule: claude-strunk

Generated: 2026-12-22 (Active Work refreshed 2026-12-24)

## Key Invariants

- The rules are in `AGENTS.md`; their status (check or gap) is in `docs/invariants.md`. This capsule holds only what those two files do not.
- Root cause of most past defects: a fact written by hand in several places, with a check on at most one. The compat table got probes in v0.3.0; the other 13 skills, the README table and the descriptions have none yet.
- Master is the install channel. The central marketplace entry has a URL and no tag, and its validator refuses a pin. A push to master reaches new installers under the old version label.
- The repo is not docs-only any more: `hooks/`, `dev/bin/` and `dev/tests/` hold code and tests. A change there needs a test.
- Skills are model-invoked; firing is not guaranteed. There are no `commands/`.

## Architecture Decisions

- One gate script (`dev/bin/release-checks`) serves the release and CI. Today it runs the linter and the compat probes, and no test file (PRD 00019).
- `dev/bin/release` is a shim over `../claude-plugins/scripts/release-plugin`. Order of pushes: plugin, tag, marketplace. The GitHub Release step exists there since 2026-12-14, one hour after v0.3.0, so v0.3.0 has no GitHub Release (backfill: step 3 of the plan in `buvis/claude-plugins`).
- The compat probes run on uv-managed interpreters only (`UV_PYTHON_PREFERENCE=only-managed`): a system Python with setuptools makes `distutils` importable.
- The doctrine is on by default with the opt-out `STRUNK_NO_DOCTRINE=1`. The hook fails open, so a skill must not rely on it.
- `ground_prd.py` reads a backticked CamelCase or snake_case word on a line with a citation as a symbol that must be at the cited lines. Keep such words out of backticks in a PRD's Problem paragraph, or put new text in a fenced block.

## Component Boundaries

- `skills/` (14 skills) is the product. `hooks/` is the only code that runs in a user's session.
- Consumers outside the repo, none with a contract:
  - `~/.claude/hooks/strunk-ruling-inject.py` injects the skill bodies by file extension (7,760 deliveries by 2026-12-22). It names 11 skills and reads the plugin cache.
  - `buvis/agent-skills` holds 11 compatibility copies for other hosts. Four are stale.
  - `buvis/claude-plugins` holds the marketplace entry and the shared release script.

## Active Work

### Batch 202612241334
- [x] 00016-fix-testing-rulings-v1.md (1 cycle)
- [x] 00017-fix-web-rulings-v1.md (1 cycle, lane: solo/no_production_code)
- [parked] 00018-harden-overengineering-skills-v1.md (cap_regression at cycle 2/2 — see `prds/hold/`; triage stubs 00025-00027 minted; do not re-review or un-park from the loop)
- [ ] 00019-harden-release-gate-v1.md (in progress, build/catchup done 2026-12-24)
- [ ] 00020-add-catalog-check-v1.md
- [ ] 00021-probe-python-rulings-v1.md
- [ ] 00022-add-scheduled-run-and-freshness-v1.md
- [ ] 00023-add-shell-patterns-skill-v1.md
- [ ] 00024-trim-textbook-rulings-v1.md

Observations: lane classification is not sticky across re-entry — `autopilot enter`'s frontmatter normalization re-derives `lane`/`lane_effective` from the PRD text on every Phase 0 pass, which overwrote 00016's `full`/`uncardable` fallback (set after the fast-track card renderer found it uncardable) back to `fast-track`/`card_sized` mid-review, after tasks 1-8 had already run in the full lane and cycle 1 had converged with tasks 7-8 queued for the Tail sweep. Restored `lane_effective`/`lane_reason` by hand before resuming; a PRD re-entered mid-build after this reclassification should be checked against its actual task/review state before trusting the lane the entry step reports. Remaining backlog: 00018 to 00024, from the evolution assessment of 2026-12-22. Order and release points: `docs/dev/project-management/audit-results/evolution-roadmap-2026-12-22.md`.
- Intake: 00015 (probe every compat row, deferred), 00025 (install channel, owner decision), 00026 (ship ruling delivery, owner decision).
- The worktree plan `plans/next-master.md` has no open step. Its scope is the follow-ups of the backlog review of 2026-12-10; the roadmap is not in it.
- Done since the last capsule: batch 202612130934 (PRDs 00003, 00004, 00007, 00009), its triage, v0.3.0 (2026-12-14), the cutover from ponytail (2026-12-22).

## Related context

- topic: "harden overengineering skills and credit their source" (PRD 00018 title). Top hit beyond the PRD itself: `reviews/00009-absorb-ponytail-essence-v1-review-1.md:58` (R16, Blake) — flagged the "stop <skill>"/"normal mode" revert phrases and the extra `-M deps` metric as harmless ponytail carry-overs at port time. 00018 now removes those same "normal mode" lines as residue; Blake's review explains why they were there, not that they are newly wrong. `engram status --scope portfolio`: memory stale=23 dead=1; prd stale=82 dead=552; code stale=262 dead=690 (portfolio-wide, not specific to this repo).

- Review harvest: several `docs/dev/tmp/*review*.md` scratch files failed to parse (missing frontmatter) — expected, they are scratch, not durable review files.

## GitHub State

- 2026-12-22: 0 open issues, 0 open PRs, no branch but master. Tags v0.1.0 to v0.3.0; no GitHub Release. The repository description still says "Svelte".
- CI: `lint` green on master (latest 2026-12-22); CodeQL default setup green. One old red run: `ff283ec` (2026-12-13), fixed by `5170156`.
- Master is not protected.

## Project Health

- Healthy and small. No Critical finding in the assessment; 2 High (wrong rulings with no check; stale copies in another repo).
- Process cost is high for the size: 51 of 111 commits in 12 months touch only `docs/dev/project-management/`, and each PRD of the last batch hit the rework cap. Cause in this repo: facts had no probe, so reviewers could not agree. The new PRDs bind each fact to a probe or an exact text.

## Project Memories

- [[use-release-script]]: release with `dev/bin/release`; never a manual version bump.
- [[docs-only-coverage-gate]]: the "n/a" coverage convention applies only to a diff that touches markdown alone.
