# Project Capsule: claude-strunk

Generated: 2026-12-22 (full catchup 2026-12-30)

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

### Batch 202612301004 (branch `feature/compat-coverage`, worktree lane of `support/backlog-review`)
- [x] [00015-probe-compat-table-rows-v1.md](../prds/done/00015-probe-compat-table-rows-v1.md) (2 cycles). Gate-only: no `skills/`, `hooks/` or `.claude-plugin/` change, no push, no release.
- [ ] [00032-probe-compat-alternatives-v1.md](../prds/backlog/00032-probe-compat-alternatives-v1.md): its `eligibility:` line (00015 in `done/`) now holds. 00026 in backlog, 00025 on hold.

Observations: the review ran on Kiro claude-opus-5.5 lanes because native Claude and Copilot were quota-held. The table defects in [the baseline record](../audit-results/compat-row-coverage-baseline.md#table-defects-found) need the attended release (parent plan step 4).

Recount at `7988ee7` (same gate, table and tests as `9feb4a8`): 83 rows, 37 matched by an exact first-cell subject; 19 PEP 594 modules, 3 matched; the old gate misses 47 row and 16 module deletions. An earlier partial note that said 40/43 and 0/19 counted PEP 594 subjects as row matches.

Facts that shape 00015 (checked 2026-12-30 on uv-managed 3.11.18, 3.12.16, 3.13.18, 3.14.10, 3.15.2): `typing.Hashable`, `typing.Sized` and `shutil.rmtree(onerror=)` raise no `DeprecationWarning` on any of them; `typing.ByteString` warns only on 3.15; `tarfile.extract()` without a filter warns on 3.12 and 3.13 only (3.14 made `data` the default); `msilib`, `nis`, `ossaudiodev` and `spwd` are absent on every macOS build. CI runs on Ubuntu, so a platform module can differ there.

## Related context

- Repo and portfolio returned the same top hits: `dev/bin/verify_compat_probes.py:389-404` (`_parse_compat_table_boundaries`, 0.0164) and the 00007 cycle 2 review, line 116 (0.0161, also in three worktrees): "Prose can stand in for a moved table row". It is the origin of the exact-token and every-section boundary rules that 00015 builds on.
- Topic was "compat coverage Probe every compat-table row". `engram status --scope portfolio` printed only scope names, no stale/dead counts. Harvest could not parse `202612130934-triage.md` (no frontmatter).

## GitHub State

- 2026-12-30 10:20 CET. No open issues, pull requests or GitHub Releases. Active remote branches: master and `support/backlog-review`. `feature/compat-coverage` is local only.
- Lint and CodeQL passed on master (2026-12-29). The last master failure was ShellCheck SC2016 at 9567ff0, fixed by 3fef7b2.
- CI (`.github/workflows/lint.yml`) runs `dev/bin/release-checks`, ShellCheck on a fixed list of scripts, and each `dev/tests/*.test.sh` on ubuntu-latest. A new test script is not linted until it joins that list.
- Master is not protected.

## Project Health

- Healthy and small. No Critical finding in the assessment; 2 High (wrong rulings with no check; stale copies in another repo).
- Process cost is high for the size: 51 of 111 commits in 12 months touch only `docs/dev/project-management/`, and each PRD of the last batch hit the rework cap. Cause in this repo: facts had no probe, so reviewers could not agree. The new PRDs bind each fact to a probe or an exact text.

## Project Memories

- [[use-release-script]]: release with `dev/bin/release`; never a manual version bump.
- [[docs-only-coverage-gate]]: the "n/a" coverage convention applies only to a diff that touches markdown alone.
