# Backlog review - claude-strunk - 2026-12-10

Verdict: GO

Mode: report-only (steps 1-7) at first. The two apply passes under "Decisions applied" then edited, merged and moved PRDs.

Main cause: the backlog was written June-September 2026 and the repo moved on 2026-07-13.
`dev/bin/release` became a 20-line shim over `../claude-plugins/scripts/release-plugin` (f592f52),
v0.1.4 and v0.2.0 shipped, and the skill count went from 8 to 11. Five of six PRDs still describe
the old release script. Three PRDs also run a public release inside the unattended loop.

## Map

| # | PRD | template | lines | subsystems | depends on | verdict |
|---|-----|----------|-------|------------|------------|---------|
| 00003 | add-release-skill-lint-v1 | minimal | 67 | `dev/bin/` (new lint-skills, release wiring), `.github/workflows/` | none | READY |
| 00004 | fix-compat-table-accuracy-v1 | minimal + Appendix | 81 | `skills/check-python-compat/` (table, SKILL.md), CHANGELOG, release | none | READY (absorbed 00008) |
| 00006 | publish-github-releases-v1 | minimal | 47 | `dev/bin/release`, GitHub Releases (external) | none stated; in fact `buvis/claude-plugins` | HOLD (in `hold/`) |
| 00007 | add-compat-verify-script-v1 | minimal | 69 | `dev/bin/` (verify-compat, probes, release wiring), CI workflow | 00004 (stated), 00003 (CI, conditional) | READY |
| 00008 | raise-compat-floor-to-3.11-v1 | minimal | 71 | `skills/check-python-compat/`, README, `dev/bin/verify-compat*`, CHANGELOG, release | 00004, 00007 (conditional) | HOLD (absorbed into 00004; in `hold/`) |
| 00009 | absorb-ponytail-essence-v1 | standard | 230 | `hooks/` (new), 3 new skills, CHANGELOG, release, operator machine `~/.claude` | none | READY (split; cutover is an attended hand-off) |

Inventory: `backlog/` holds only the six PRD files. `wip/` and `done/` exist and are empty. `hold/`,
`discovery/` and `intake/` do not exist. Sequence numbers are unique. 00001 and 00002 were deleted
after their batch; 00005 was absorbed into 00003. No frontmatter on any PRD.

## Findings

### Blocking

- [00003] D Grounding: the wiring target is gone. "`dev/bin/release` checks only that each skill dir has a `SKILL.md` (`dev/bin/release:73-76`)", "Wire a `step \"linting skills\"` into `dev/bin/release` preflight, before the version computation", "plus `\"$SCRIPT_DIR/lint-skills\"` ... after the SKILL.md-exists loop", "all 8 skills pass". Today `dev/bin/release` has 20 lines and no preflight; the SKILL.md loop is `dev/bin/release-checks:6-8`; `on_error`/`step` exist only in `../claude-plugins/scripts/release-plugin`; `skills/` holds 11 skills. `ground_prd.py` also reports `python-patterns/SKILL.md:30-43` as missing (bare path). -> fails as: wrong-TDD lock-in. Fix: replace every `dev/bin/release` wiring reference with "`dev/bin/release-checks` calls `dev/bin/lint-skills` after its SKILL.md loop"; change the Module `release (preflight wiring)` Location to `dev/bin/release-checks`; drop the `on_error`/`step` convention line (keep `set -euo pipefail`); change "all 8 skills pass" to "every directory under `skills/` passes (11 on 2026-12-10)"; write the citation as `skills/python-patterns/SKILL.md:30-43` (the lines still hold the fence comments).
- [00003] B Executability: "`chmod +x dev/bin/lint-skills` - Acceptance: the file is executable." -> fails as: unattended hang (the review skill lists `chmod +x` as a step the unattended profile prompts on). Fix: change the task to "stage the file with `git add --chmod=+x dev/bin/lint-skills` - Acceptance: `git ls-files -s dev/bin/lint-skills` shows mode 100755", or pre-authorize `chmod` before the batch.
- [00003] B Executability: Phase 2 acceptance needs the remote. "`gh workflow list` shows it after push; the run on master is green", "a throwaway branch with a deliberately broken skill ... gets a red run; branch deleted afterward" (twice). The work phase must push unreviewed commits to `origin/master`, push and delete remote branches, and wait for GitHub Actions. -> fails as: unattended hang. Fix: make the three criteria local: (1) `.github/workflows/lint.yml` exists and `rg` finds `push`, `pull_request`, `dev/bin/lint-skills`, `jq empty` and the version comparison; (2) the same commands the workflow runs exit non-zero against a fixture skill with a mismatched `name:`; (3) the version comparison exits non-zero against a fixture `plugin.json`/`marketplace.json` pair. Move "first run on master is green" to a post-batch follow-up. Needs the author.
- [00003] C Coherence: the CLI contract reads two ways. "**Exports**: CLI `dev/bin/lint-skills` (no args; scans `skills/*/`)" against "extract the pre-rewrite file ... into a temp skill dir and confirm lint-skills reports the ... violation". A no-args script cannot lint a temp dir. -> fails as: wrong-TDD lock-in. Fix: change Exports to "CLI `dev/bin/lint-skills [skills-root]` (default `skills`; scans `<skills-root>/*/`)" and name the temp root in the proof task.
- [00003] B Executability: the dead-link rule has no definition. "every relative file path referenced in SKILL.md (for example `references/foo.md`) exists". The skills also name `pyproject.toml`, `tests/` and similar paths in user projects. The planner must invent which tokens count, and "all skills pass" then pins that guess. -> fails as: wrong-TDD lock-in. Fix: write "every backticked token or markdown link target that starts with `references/`, `scripts/` or `assets/` resolves relative to the skill dir".
- [00004] D/B: the release task is stale and runs inside the loop. "Run `dev/bin/release patch` ... Acceptance: v0.1.4 tagged and pushed, CHANGELOG `[Unreleased]` stamped (this fix plus the two batch entries already waiting there) ... Do NOT skip or defer". v0.1.4 and v0.2.0 exist (tags; `72e817c`, `8098d05`). The shared script requires a clean tree in this repo and in `../claude-plugins`, pushes `master`, a tag and the central marketplace, and does so before the review phase sees the work. Success Criteria repeats "v0.1.4 is released". -> fails as: unattended hang. Fix: delete Phase 2 and the last Success Criteria bullet; end the PRD at the CHANGELOG entry; record "release after the batch, attended" in this report. Needs the author (the PRD says "Do NOT skip or defer").
- [00004] B Executability: the core criteria are open-ended. "Every existing row checked against the official What's New page", "a diff where every changed row can be traced to a specific source section", "No row contradicts the official What's New pages for 3.10-3.14". No command checks these, and each of three review lenses can find a new row to dispute (PRD 00002's doubt review found 9). -> fails as: rework thrash. Fix: bound the scope to Appendix S1-S5 and S9, the PEP 758 row, the "Added in 3.13" section and the 3.12-3.14 removed-API lists; make acceptance mechanical (`rg -c "PEP 758"` >= 1 in the table, `rg "^## Added in 3.13"` hits, the isinstance row sits in the 3.11 section, the SKILL.md tomllib fix compiles with `python3 -c`), and require a per-finding disposition table in the commit body. Needs the author (narrows "every row").
- [00004] B Executability: Phase 0 needs live web sources. "Gather sources: official What's New for 3.10, 3.11, 3.12, 3.13, 3.14, plus PEP 758, PEP 765, PEP 696, PEP 594 - Acceptance: each source fetched and indexed, not recalled from memory." Network fetch permission in the unattended profile is not verified; "fetched and indexed" has no file assertion. -> fails as: unattended hang. Fix: pre-authorize fetches of `docs.python.org` and `peps.python.org` before the batch, or make `uv run --python 3.1x` probes the primary evidence (the Appendix audit used them) and write the source URLs into the table header note as the checkable output. Needs the author.
- [00004] Step 1 grounding (mechanical): `ground_prd.py` reports 7 missing citations in the Appendix, all bare file names: `compat-table.md:85-87`, `SKILL.md:39`, `compat-table.md:100,141`, `compat-table.md:43`, `compat-table.md:34`, `python-testing/SKILL.md:34`, `SKILL.md:36`. -> fails as: stall (premise check trips on an unresolvable citation). Fix: prefix `skills/check-python-compat/references/` on the table citations and `skills/check-python-compat/` on the SKILL.md citations; write `skills/python-testing/SKILL.md:35` (the async line moved from 34 to 35). The other line numbers still match today.
- [00006] D Grounding: the PRD edits a script that no longer holds the logic. "Extend `dev/bin/release` with a final step", "same awk extraction pattern the preflight already uses", "Preflight gains `gh` in the required-tools loop", "after the marketplace push". All of that code is in `../claude-plugins/scripts/release-plugin` (another repo, outside the batch write scope). The only post-bump hook, `dev/bin/release-build`, runs before the commit and the tag, so `gh release create --verify-tag` cannot run there. -> fails as: stall. Fix: HOLD. Re-create the PRD in `buvis/claude-plugins` against `scripts/release-plugin` (all plugin repos gain the step), or re-spec a post-release hook there first. Needs the author.
- [00006] B Executability: the backfill is a public external action and its list is stale. "Backfill releases for v0.1.0-v0.1.3 ... Acceptance: the repo's Releases page lists all four tags". Six tags exist now (v0.1.4, v0.2.0 added). Creating public Releases needs `gh` credentials and is an external publish that the loop must not make unreviewed; "Releases page lists" is not a command. -> fails as: unattended hang. Fix: move the backfill out of the PRD to an attended one-time hand-off (six `gh release create` commands), or HOLD with the item above. Needs the author.
- [00007] D Grounding: same stale wiring as 00003. "Wire a `step \"verifying compat table\"` into `dev/bin/release` preflight", "Add `step \"verifying compat table\"` plus `\"$SCRIPT_DIR/verify-compat\"` to `dev/bin/release` preflight", "Match the existing `release` conventions: ... the `on_error`/`step` helpers". -> fails as: wrong-TDD lock-in. Fix: wire the call into `dev/bin/release-checks`; change the Module `release (preflight wiring)` Location to `dev/bin/release-checks`; drop the `on_error`/`step` line; change "`dev/bin/release` aborts before the version bump" to "`dev/bin/release-checks` exits non-zero".
- [00007] B Executability: "`chmod +x` both files". -> fails as: unattended hang. Fix: "`git add --chmod=+x dev/bin/verify-compat` - Acceptance: `git ls-files -s` shows 100755" (the probe file is run through `uv run` and needs no exec bit), or pre-authorize `chmod`.
- [00008] B Executability: the release task runs inside the loop. "Run `dev/bin/release minor` - Acceptance: version tagged and pushed, central marketplace bumped", and Success Criteria "Released via `dev/bin/release`". Same mechanism as 00004. -> fails as: unattended hang. Fix: delete Phase 2 and the last Success Criteria bullet; note "minor release, attended, after the batch". Needs the author.
- [00008] B Executability: the go/no-go gate is a live web check with no skip path. "python.org shows 3.10 EOL and 3.15.0 final released; fetch the final 3.15 What's New - Acceptance: both events confirmed live". If 3.15.0 is not final, or the fetch prompts, the PRD cannot continue and says nothing about what to do. -> fails as: unattended hang. Fix: confirm both events now (attended), write the confirmation date and the 3.15.0 release date into the PRD, replace the task with "Premise: 3.15.0 final released on <date>; `uv run --python 3.15 python -V` prints 3.15.x; if not, skip and report", and pre-authorize the `docs.python.org` fetch. Needs the author.
- [00009] B Executability: the operator cutover edits the machine that runs the loop. "`claude plugin uninstall ponytail@ponytail`; `claude plugin marketplace remove ponytail`; `~/.claude/plugins/cache/ponytail` and `~/.claude/.ponytail-active` removed; settings.json carries no ponytail entries", plus "upgraded strunk installed locally". These write outside the repo (the unattended write fence), change `~/.claude/settings.json` and the installed plugin set mid-batch, and need an interactive `/plugin update`. -> fails as: loop self-harm. Fix: split. Keep the repo work (hook, three skills, CHANGELOG) in 00009; move Feature "ponytail removal", the "Operator cutover" task and the two operator-machine Success Metrics to an attended hand-off (or a new PRD parked in `hold/`). Needs the author.
- [00009] B Executability: the release task runs inside the loop. "Release strunk minor (depends on: Phase 1) - Acceptance: `dev/bin/release minor` succeeds". Same mechanism as 00004. -> fails as: unattended hang. Fix: remove the task and Feature "strunk minor release" from the unattended PRD; keep the CHANGELOG entries as the deliverable; release attended, then do the cutover. Needs the author.
- [00009] Step 1 citation (mechanical): `check_links.py` reports a dangling citation at line 5, "`~/.claude/dev/local/audit-results/2026-07-14-claude-setup-brutal-review.md`". The file is now at `~/.claude/docs/dev/project-management/audit-results/2026-07-14-claude-setup-brutal-review.md`. -> fails as: stall. Fix: write the new path.
- [00009] D Grounding: the cutover premises are false today. Risks: "`~/.claude/settings.json` now carries a `statusLine` block that runs the ponytail badge script ... the cutover deletes that block". The block at `settings.json:318-320` now runs `$HOME/.config/herdr-app/mods/my-agents/claude-statusline.sh`; deleting it removes an unrelated status line. Acceptance "`rg -c ponytail ~/.claude/settings.json` exits 1" cannot pass: `settings.json:407` holds an unrelated string naming `plugins/marketplaces/ponytail/.env.example`. Problem Statement "no statusline is configured" is stale too. -> fails as: wrong-TDD lock-in. Fix: in the split-out cutover, delete only `enabledPlugins["ponytail@ponytail"]` and `extraKnownMarketplaces.ponytail`; test with `jq -e '.enabledPlugins["ponytail@ponytail"] // .extraKnownMarketplaces.ponytail' ~/.claude/settings.json` exiting 1; drop the statusLine deletion and the "STATUSLINE SETUP NEEDED" claims. Needs the author.

### Non-blocking

- [all] Hygiene: `git status` shows `?? docs/` - the whole `docs/dev/project-management/` tree, the six PRDs included, is untracked, and `.gitignore` has an uncommitted `docs/dev/tmp/` line. create-prd step 6 requires each PRD committed on the default branch. `release-plugin` also refuses a dirty tree. Fix: commit the tree and the `.gitignore` line before any batch.
- [all] A Compliance: no PRD has frontmatter, so `default_model` and `model_tier_rationale` are missing (create-prd step 5.6 decides them for every PRD). See Frontmatter tuning.
- [00003, 00004, 00006, 00007, 00009] Step 1 grounding (mechanical, downgraded): `ground_prd.py` reports 22 `unresolved` symbols. Three are `on_error` (00003:23, 00006:18, 00007:19) and are real; the Blocking wiring findings cover them. The other 19 are tool noise, not repo symbols: `head`, `tail` (00003:23, 00006:15, 00007:19), `shellcheck` (00003:57), `typing.TypeIs`/`typing.ReadOnly`/`ReadOnly` (00004:19,62,74; 00007:16), `sys.version_info` (00007:35), `statusLine`, `a99cdf8a`, `extraKnownMarketplaces.ponytail` (00009:218,221). No failure mechanism applies, so they are not Blocking. Fix: none needed for the loop; drop the backticks or reword if the gate must exit 0.
- [00003] C Coherence: "Write `dev/bin/lint-skills` with the five checks" - the Must-have list holds six bullets (name, single SKILL.md, description, heading hierarchy, fence-aware scan, relative paths). Fix: write "the per-skill checks listed under Must have".
- [00003] C Path rule: `.github/workflows/lint.yml` appears only in a task, with no Module block or Location. Fix: add "### Module: lint workflow / Location: `.github/workflows/lint.yml`".
- [00003] A Template fit: three phases, a lint script, release wiring, a CI workflow and manifest checks sit in `minimal.md`. Consider `standard.md` so the features get `#### Feature:` headings for the coverage gate.
- [00003, 00007] G Tests: the proofs are one-off ("Prove the heading check catches the real bug", "temporarily inverting one expected value ... then revert"). Nothing persists that would catch a regression. Fix: keep the fixture and a small self-test script in the repo (for example `dev/tests/`), run from `release-checks`.
- [00003] D: "`gh workflow list`" pushes of `.github/workflows/` need a PAT with `workflow` scope; the agent PAT's scopes were not checked.
- [00004] C: "`grep 758` hits the table" matches any "758". Fix: `rg -c "PEP 758"`.
- [00004] Problem text is stale: "PEP 758 is confirmed absent as of 2026-06-09". Still true today (no "758" in the table), but restamp the date.
- [00006] C: "Independent of PRDs 00003-00005" - 00005 no longer exists. E: 00003, 00006 and 00007 all name `dev/bin/release` as the file to edit (same-file contention on a file none of them should touch).
- [00007] B: "If a CI lint workflow exists at implementation time (backlog 00005, possibly folded into 00003), add a verify-compat step" and the matching task defer a known fact to run time. 00003 is lower-numbered and creates `.github/workflows/lint.yml`. Fix: state "add a verify-compat step to `.github/workflows/lint.yml` (created by 00003)" and add that file to a Module Location.
- [00007] B: `uv run --python 3.10`..`3.14` downloads five interpreters on first run (network in the loop and in every release preflight). Pre-warm the uv cache before the batch.
- [00008] A: file name `00008-raise-compat-floor-to-3.11-v1.md` has a dot in the slug. Fix on the next rename: `...-to-3-11-v1.md`.
- [00008] Text is stale: "**Date-blocked: not actionable before October 2026**" - the date passed two months ago; the table header still says 3.10 "remains the correct floor until then".
- [00008] B: conditional tasks "If verify-compat exists" / "or the task is recorded N/A because 00007 has not shipped" - decide now from the final batch order and write it as fact.
- [00008] B: "`rg \"3\\.10\"` over `skills/` and `README.md` returns only historical version-boundary rows, no guidance targeting 3.10" needs judgment. Fix: list the exact lines allowed to keep "3.10".
- [00009] F: 230 lines, over the ~200-line split rule; the split in Reshapes fixes it.
- [00009] B: "create-skill validator green" names no command. The validator is `~/.agents/skills/create-skill/scripts/validate_skill.py` (outside the repo; its CLI was not checked). Fix: write the exact command in each Acceptance.
- [00009] C Path rule / features-tasks: Risks promises the kill-switch "named in the README and CHANGELOG", but no task edits `README.md` and the tree omits it; the README skill table also needs three new rows (README/frontmatter parity was fixed three times on 2026-07-13). The harvest-debt "fixture file" has no path. The tree root is `claude-strunk/`, so its paths are not repo-relative. Fix: add `README.md` and the fixture path to the tree and a task; drop the root line.
- [00009] C: Risks "grow the budget deliberately (it is a gate, not a law)" against the hard "`wc -c hooks/doctrine.txt` <= 600". Keep one.
- [meta] `meta/project-capsule.md` (generated 2026-06-09) is stale: it lists 8 skills, an unreleased v0.1.4, a backlog with 00005, and the old release script.

### Questions

- [00004, 00007, 00008] The floor date has passed. Should the batch still repair and probe the 3.10 rows (00004 S4, S5, S9 and "every alternative works on 3.10"; 00007's 3.10 matrix) when 00008 deletes them in the same batch? See Reshapes.
- [00008] Is Python 3.15.0 final released? Not verified in this review (no network check ran).
- [00009] The SessionStart doctrine is on by default for every public strunk user, with an env opt-out. The source decision is operator-centric. Is default-on intended for the public plugin?
- [00009] The three skills and the doctrine are ports of DietrichGebert/ponytail (MIT, `LICENSE` in the plugin cache). Should the PRD require an attribution line in the ported files or in `LICENSE`/README?
- [00006] Should GitHub Release creation be a shared feature of `release-plugin` for all buvis plugins, or strunk-only?

## Reshapes

- Merge 00008 into 00004 (keep number 00004), then run 00007 against the final table. Reason: 00008's trigger date passed, so 00004 would fix 3.10 fallbacks and 00007 would build a 3.10-3.14 matrix that 00008 removes right after. One compat pass to 3.11-3.15 costs one review cycle instead of three. Condition: 3.15.0 final is confirmed. If the author keeps 3.10 for now, move 00008 to `hold/` with an `eligibility:` or a date note instead.
- Split 00009: part 1 (number 00009) = doctrine hook, three skills, README and CHANGELOG, all in-repo and headless. Part 2 = release plus operator cutover, attended; hand-off list or a PRD parked in `hold/`.
- Hold 00006: re-create it in `buvis/claude-plugins` against `scripts/release-plugin`.
- Remove the in-loop release tasks from 00004, 00008 and 00009; one attended release after the batch covers all of them.

## Gaps

- Appendix S6 and S7 of 00004 are marked "separate work" and no PRD owns them. Both defects are still in the tree: `skills/python-testing/SKILL.md:35` ("silently not collected"), `skills/python-testing/SKILL.md:8` and `skills/rust-testing/SKILL.md:8` (blanket coverage targets).
- No PRD gives the repo a persistent test surface (lint fixtures, hook test). 00009 adds the first executable product code (`hooks/inject_doctrine.py`) with only pipe-test acceptance.
- 00003's lint does not cover `hooks/hooks.json` or README/frontmatter parity, the defect class fixed three times on 2026-07-13.
- No GitHub Releases exist (`gh release list` returned nothing while authenticated); with 00006 on hold nothing in this batch closes that.
- No owner for refreshing `meta/project-capsule.md`. Run `/assess-evolution` if a wider roadmap check is wanted.
- Post-batch follow-up (00003): the first run of `.github/workflows/lint.yml` on master must be green. The PRD checks the workflow only locally.
- Attended release and ponytail cutover (split out of 00009 on 2026-12-10). Do it after the batch. The release comes before the cutover. One minor release also ships the 00004 floor raise.
  1. Wait until the batch ends and PRD 00009 is in `docs/dev/project-management/prds/done/`.
  2. Go to the repo: `cd ~/git/src/github.com/buvis/claude-strunk`.
  3. Make sure that `../claude-plugins` is cloned and that both working trees are clean.
  4. Release strunk as a minor version: `dev/bin/release minor`.
  5. In Claude Code, type `/plugin update strunk@buvis-plugins`.
  6. Restart Claude Code.
  7. Find the new version number: `ls ~/.claude/plugins/cache/buvis-plugins/strunk`.
  8. Test the hook: `echo '{}' | python3 ~/.claude/plugins/cache/buvis-plugins/strunk/<version>/hooks/inject_doctrine.py`. Expected result: the doctrine text.
  9. If step 8 shows no doctrine text, stop here. Keep ponytail installed.
  10. Uninstall ponytail: `claude plugin uninstall ponytail@ponytail`.
  11. Remove the ponytail marketplace: `claude plugin marketplace remove ponytail`.
  12. Warning: in the next steps, change only the two ponytail keys. Do not change `statusLine`, because it runs the herdr script.
  13. Run `jq -e '.enabledPlugins["ponytail@ponytail"]' ~/.claude/settings.json`. Expected result: it prints `null` and exits with code 1.
  14. If the exit code is not 1, delete the key `ponytail@ponytail` from `enabledPlugins` in `~/.claude/settings.json`. Then do step 13 again.
  15. Run `jq -e '.extraKnownMarketplaces.ponytail' ~/.claude/settings.json`. Expected result: it prints `null` and exits with code 1.
  16. If the exit code is not 1, delete the key `ponytail` from `extraKnownMarketplaces` in `~/.claude/settings.json`. Then do step 15 again.
  17. Delete the ponytail marker file: `rm ~/.claude/.ponytail-active`. (link-ok: this step deletes the path.)
  18. If `~/.claude/plugins/cache/ponytail` still exists, delete it: `rm -rf ~/.claude/plugins/cache/ponytail`. (link-ok: this step deletes the path.)
  19. Restart Claude Code. Expected result: the session starts with the strunk doctrine and without the ponytail block.

## End state after this batch

If the fixes land and the batch runs: `release-checks` lints all skills and verifies the compat table; CI guards master; the compat table is correct and probed; strunk owns a 600-byte minimalism doctrine hook and three over-engineering skills. Still open: every release (attended), the ponytail cutover on the operator machine, GitHub Releases (cross-repo), S6/S7 skill defects, a persistent test surface, and README parity checks. Run as written today, the batch would stall or publish unreviewed releases on five of six PRDs.

## Frontmatter tuning

| PRD | suggestion | why |
|-----|------------|-----|
| all | run create-prd step 5.6 and write `default_model` + `model_tier_rationale` | missing everywhere; no PRD gives exact final text in task lines, so the `sonnet` conditions do not hold |
| 00003 | `default_model: opus` | invented predicate (numbered-sibling heading rule, fence-aware scan) |
| 00004 | `default_model: opus`, `design: skip` | docs-only, but a wrong fact degrades silently with no test |
| 00007 | `default_model: opus` | invented probe set; equivalence to the table |
| 00008 | `default_model: opus`, `design: skip` | judgment on which rows to fold or delete |
| 00009 | `default_model: opus`, `rework_cap: 3` | generative prose is the deliverable (doctrine, three skills) |

## Checks not run or not verified

- `ground_prd.py` was run on `prds/backlog` only; `prds/wip` is empty, so the second argument was omitted.
- Budget (plan-tasks 4.5-4.6): not computed per task. All touched files are small (largest PRD 230 lines, largest target file 180 lines); no stall risk seen. Rules read from autopilot 0.10.0 `plan-tasks/SKILL.md`.
- Python 3.15.0 final and 3.10 EOL status: not verified (no web fetch).
- Unattended permission profile: whether `chmod`, web fetch, `gh`, and pushes prompt under warden was not tested; findings follow the review skill's stated list.
- Agent PAT scopes (`workflow`, release creation): not checked.
- `validate_skill.py` CLI shape: not checked.
- Relative-path references in the current skills: only `references/` was searched (2 hits, both resolve); a wider search failed on a quoting error and was not repeated.
- Lens D ran inline (6 PRDs, under the subagent threshold).
- The 19 `unresolved` tool-noise rows were downgraded from the skill's default Blocking; see Non-blocking.

## Decisions applied

Applied 2026-12-10: the 8 Blocking findings that need no author input; 7 closed, 1 applied in part (00004 grounding). 12 Blocking stay open: that one, plus the 11 "Needs the author" findings (00003 x1, 00004 x3, 00006 x2, 00008 x2, 00009 x3), which were not touched. No finding was rejected.

- [00003] D Grounding (release wiring): applied. Wiring now targets `dev/bin/release-checks` (Problem citation `dev/bin/release-checks:6-8`, Must-have, Module Location, Phase 1 task and acceptance); `on_error`/`step` dropped; "all 8 skills" now "every directory under `skills/` (11 on 2026-12-10)"; citation `skills/python-patterns/SKILL.md:30-43`. The Module Responsibility and Exports lines were reworded to match the new Location.
- [00003] B `chmod +x`: applied. Task is now `git add --chmod=+x dev/bin/lint-skills`, acceptance mode 100755.
- [00003] C CLI contract: applied. Exports is `dev/bin/lint-skills [skills-root]`; the proof task names the temp root (`<tmp>/skills`).
- [00003] B dead-link rule: applied. Rule now names the `references/`, `scripts/`, `assets/` prefixes.
- [00004] Step 1 grounding (7 citations): applied in part, stays open. Full paths written on all 7; `skills/python-testing/SKILL.md:35`. 6 rows are gone. The S3 row `skills/check-python-compat/references/compat-table.md:100,141` is still `missing`: the path and lines resolve, but `ground_prd.py` also wants the backticked symbols of the PRD line (`TypeIs`, `ReadOnly`) at the cited lines, and S3 cites those lines to show the symbols are absent. Deferred: closing it needs a reworded S3 row (drop the citation or the backticks) or a waiver, which is the author's call.
- [00007] D Grounding (release wiring): applied. Solution, Must-have, Module Location, Phase 2 task and acceptance now target `dev/bin/release-checks`; `on_error`/`step` dropped. The Module Responsibility and Exports lines were reworded to match.
- [00007] B `chmod +x`: applied. Task is now `git add --chmod=+x dev/bin/verify-compat`, acceptance mode 100755.
- [00009] Step 1 citation: applied. Line 5 cites `~/.claude/docs/dev/project-management/audit-results/2026-07-14-claude-setup-brutal-review.md` (file exists).

Re-run after the edits: `ground_prd.py` reports 21 rows: the one `missing` citation above (00004:74) and 20 `unresolved` symbols: the 19 tool-noise rows from Non-blocking (two of them `head`/`tail` at 00006:15) and `on_error` at 00006:18 (00006 is HOLD, not edited). `on_error` is gone from 00003 and 00007. `check_links.py` reports no PRD row; its one remaining row is line 48 of this report, which quotes the old 00009 path.

### Decision walk 2026-12-10

The user and the main session decided the 12 open Blocking findings; this pass applied them. All 12 are closed. No finding was rejected.

- [00004 + 00008] Merge: applied. 00008 is merged into 00004 (number and file name kept), now 79 lines. 00004 raises the compat floor to 3.11 (table 3.11-3.15, 3.10 rows and fallbacks deleted, every floor statement in the table, SKILL.md and README retargeted, "Added in 3.15" section) and fixes the rows bounded to S1-S5, S9, PEP 758, "Added in 3.13" and the 3.12-3.14 removed-API lists. Acceptance is rg counts and section hits, a `python3 -c` compile of the SKILL.md PEP 758 fix, and an S1-S9 disposition table in the commit body. Evidence is local `uv run --python 3.1x` probes; the What's New and PEP URLs go into the table header. The live web gate is now the premise "`uv run --python 3.15 python -V` prints 3.15.x; if not, stop and report" (3.15.2 on 2026-12-10). Phase 2 (release) and its Success Criteria line are deleted: minor release, attended, after the batch. The S3 Appendix row names TypeIs and ReadOnly without backticks, so its grounding row is closed. 00008 moved to `docs/dev/project-management/prds/hold/`: absorbed into 00004. Adaptations: the floor raise deletes the tomllib quick-fix (S9 closes by deletion, as do S1, S4 and S5), so the compile check runs on the new PEP 758 fix `except (ValueError, TypeError):`; 00008's conditional verify-compat task is gone, because 00007 runs after 00004 on the new matrix; a probe run on 2026-12-10 (3.11.18, 3.12.16, 3.13.18, 3.14.10, 3.15.2) named the minimum 3.15 rows and 17 missing 3.12-3.14 removals, so the acceptance can count them; the PEP 765 re-check is dropped (outside the bound).
- [00007] Matrix: applied. 3.10-3.14 is now 3.11-3.15 in Solution, Must-have, tasks and Success Criteria. The probes that cross the 3.10 boundary (isinstance flip, int-str limit, LiteralString) are gone, because 00004 deletes those rows; the harness proof now inverts the PEP 758 boundary on 3.13. No `catchup: force`: 00007 cites no compat-table line numbers.
- [00003] CI acceptance: applied. Phase 2 acceptance is local: `.github/workflows/lint.yml` exists and rg finds push, pull_request, `dev/bin/lint-skills`, `jq empty` and `.plugins[0].version`; the workflow's commands exit non-zero on a fixture skill with a mismatched `name:`; the version comparison exits non-zero on a fixture `plugin.json`/`marketplace.json` pair. The remote-branch and green-run steps are deleted. Post-batch follow-up (in Gaps): the first run on master is green.
- [00006] HOLD: applied. Moved to `docs/dev/project-management/prds/hold/`, text unchanged. The code it edits lives in `../claude-plugins/scripts/release-plugin`, so the PRD must be re-created in `buvis/claude-plugins`. The backfill of GitHub Releases is an attended hand-off, and its tag list is stale: v0.1.4 and v0.2.0 also exist.
- [00009] Split: applied. Deleted the release task, Feature "strunk minor release", Feature "ponytail removal", task "Operator cutover", the operator-machine Success Metric, the statusLine risk and the STATUSLINE nag claims. Added Capability "Documentation" (Feature "CHANGELOG and README entries", Module `docs`, `README.md` in the tree, one Phase 2 task with rg acceptance), so README and CHANGELOG stay in 00009. Now 209 lines (was 230; still over ~200, Non-blocking). The release (attended, after the batch, before the cutover) and the cutover are the hand-off in Gaps. The cutover deletes only `enabledPlugins["ponytail@ponytail"]` and `extraKnownMarketplaces.ponytail` from `~/.claude/settings.json`, each tested with `jq -e`, which must exit 1.

Re-run after the walk: `ground_prd.py` reports 8 rows, all `unresolved` tool-noise from Non-blocking (`head`/`tail` at 00003:23 and 00007:19, `shellcheck` at 00003:57, `typing.TypeIs`/`typing.ReadOnly` at 00007:16, `sys.version_info` at 00007:35). No `missing` row; the text written in this pass adds no row. `check_links.py` reports no PRD row; its one row is still line 48 of this report.
