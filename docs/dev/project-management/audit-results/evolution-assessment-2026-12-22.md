# Evolution assessment - claude-strunk - 2026-12-22

Assessed at `e02e37f` (master, v0.3.0 released 2026-12-14). Roadmap: `evolution-roadmap-2026-12-22.md` in this directory.

Method: catchup, then nine read-only auditors in parallel (lenses 1 to 9 of the assess-evolution skill, plus one project lens: ruling accuracy). Lens 4 (interface cost of change) ran inside lens 1, because the plugin has one interface. The main session then read the cited code for each finding that drives a roadmap decision. Each finding says how it was confirmed:

- **RUN**: the main session ran it.
- **READ**: the main session read the cited lines.
- **AUDITOR**: an auditor ran or read it; the main session did not repeat it.
- **UNVERIFIED**: nobody confirmed it.

Verdict: the repo is small and healthy. There is no Critical finding. The gates of v0.3.0 (skill lint, compat probes, CI) hold. One cause is behind most findings: **a fact is written by hand in several places, and at most one of them has a check.** The compat table got a check in v0.3.0. The other 13 skills, the README table, the three descriptions and the copies in other repos have none.

## Goal (INFERRED)

No goal is written down except the tagline (`README.md:7`, `.claude-plugin/plugin.json:4`). The repo had no AGENTS.md, vision or roadmap before this assessment.

Inferred goal: strunk is the one released home of the owner's coding rulings. It holds two things:

1. Short "pick a side" skills for Python, Rust and the web. Each holds only rulings that a model gets wrong without help (`README.md:28`).
2. Since v0.3.0: an always-on build-minimalism doctrine, with three over-engineering tools (PRD 00009).

Conflict: every identity text names only part 1. The two parts also disagree in shipped text: `hooks/doctrine.txt:1` says "ships one runnable check", and `skills/python-testing/SKILL.md:8` and `skills/rust-testing/SKILL.md:8` demand TDD and 80% coverage.

### Coverage: could the current plan reach the goal?

The plan is empty (no backlog PRD, no open plan step), so the answer is no. Part 2 holds as shipped. Part 1 decays: known wrong rulings keep shipping, and nothing finds the next one outside the compat table.

| Capability | Status before this assessment | Roadmap |
|---|---|---|
| Skills are structurally valid | shipped (`dev/bin/release-checks:25`, `.github/workflows/lint.yml:18`) | - |
| Python compat table is correct | shipped in part (`dev/bin/verify-compat:15`; 43 probes, about 66 to 73 rows) | intake 00015, deferred |
| Rulings of the other 13 skills are correct | missing (one fact-check in v0.1.3; named in a done report only) | PRDs 00016, 00017, 00021 |
| Rulings stay correct over time (freshness) | missing (one stamp at `compat-table.md:3`; no scheduled run) | PRD 00022 |
| Rulings are ones a model gets wrong unaided | missing (no baseline) | PRD 00024 in part; an eval is deferred |
| Skills reach the session when relevant | missing in the plugin; the owner has a private hook | intake 00026 |
| Lanes cover the owner's stack | missing (no target stack is stated; no shell lane) | PRD 00023 |
| Doctrine reaches each session | shipped (`hooks/hooks.json:3-12`, `dev/tests/hooks.test.sh:41-64`) | - |
| Debt markers can be harvested | shipped, but the pattern misses 6 of 10 real markers | PRD 00018 |
| Release gate, CI, marketplace | shipped; the gate runs no tests; master is the install channel | PRD 00019, intake 00025 |
| GitHub Releases | forward step shipped in `claude-plugins`; backfill is the open step 3 of its plan | tracked there |
| Identity text and upgrade notice for the default-on hook | missing | PRD 00020 |
| Attribution of the ponytail port | missing | PRD 00018 |
| House rules for agents | missing | done in this assessment (AGENTS.md, `docs/invariants.md`) |
| Port to other hosts (`agent-plugins`) | inventoried in a held plan of `claude-plugins`; 11 stale copies in `agent-skills` | deferred, see roadmap |

## Findings

Severity: High = wrong output reaches users now, or a defect class that recurred. Med = a real defect with a bounded effect. Low = cost or small risk.

### High

| # | Lens | Defect | Evidence | Why it matters | Cheapest fix | Status |
|---|---|---|---|---|---|---|
| H1 | accuracy, 7 | 13 of 14 skills have no check of their facts, and three wrong rulings ship now. | `skills/python-testing/SKILL.md:35` says an unmarked async test is "silently not collected": on pytest 9.2.0 it is collected and fails (RUN); on pytest 8.3.5 it is skipped with a warning (AUDITOR). `skills/e2e-testing/SKILL.md:38-39` starts `waitForResponse` after the action, which is a race (READ). `skills/rust-patterns/SKILL.md:61` `format!("failed to read {path}")` does not compile for a `PathBuf` (AUDITOR, error E0277). | A model follows a ruling. The fact-check of v0.1.3 itself added the wrong async line (`CHANGELOG.md:76`). 4 of 9 compat-table commits were corrections until that table got probes. | Fix the lines (PRD 00016), then probe the Python facts (PRD 00021). | async line: tracked without an owner (`backlog-review-2026-12-10.md:93`). The rest: NEW |
| H2 | 5 | The 11 "compatibility copies" of strunk skills in `buvis/agent-skills` are stale and have no drift check. | `agent-skills/skills/web-security/SKILL.md:18` still allows `https://cdn.jsdelivr.net` in the CSP. `agent-skills/skills/check-python-compat/SKILL.md:3` still targets 3.10. `agent-skills/skills/python-testing/SKILL.md:9,36` and `rust-testing/SKILL.md:9` hold the defects of H1 and M2 (all READ). | Codex, Kiro and Copilot sessions get rulings that strunk already fixed. | Outside this repo: resync the copies or generate them from strunk. | NEW |

### Medium

| # | Lens | Defect | Evidence | Why it matters | Cheapest fix | Status |
|---|---|---|---|---|---|---|
| M1 | 6 | `web-patterns` and `frontend-patterns` give opposite rulings on one `.svelte` edit. | Slots: `skills/web-patterns/SKILL.md:39` against `skills/frontend-patterns/SKILL.md:24`. Stores: `web-patterns:28,31` against `frontend-patterns:23`. Server state: `web-patterns:46` against `frontend-patterns:29` (READ). | The owner's hook injects both on each `.svelte` edit. | State in `web-patterns` that `frontend-patterns` wins for Svelte; remove the library lists. PRD 00017. | NEW |
| M2 | 8, 9 | Blanket coverage targets and a TDD mandate conflict with the owner's rules and with the doctrine. | `skills/python-testing/SKILL.md:8`, `skills/rust-testing/SKILL.md:8,16`, `skills/e2e-testing/SKILL.md:26` (READ). | The hook delivered `python-testing` about 3,283 times since 2026-07-17 (AUDITOR, from the hook's audit log). | Reword. PRD 00016. | lines 8: tracked without an owner. `rust-testing:16`, `e2e-testing:26`, TDD: NEW |
| M3 | 3 | `web-security` has rulings that are unsafe or incomplete when followed to the letter. | `skills/web-security/SKILL.md:32` ships HSTS `preload` by default. `:12` demands a per-request nonce always, which a static page cannot do. `:15-25` has no `frame-ancestors` and no `form-action`. `:27,48` name SRI without `crossorigin`. No cookie ruling, although "csrf" is a trigger (lines READ; the judgement is the auditor's, from knowledge, no source fetched). | `preload` is hard to undo. A fixed nonce protects nothing. | PRD 00017. | NEW |
| M4 | 2, 3 | The release gate runs no tests. | `dev/bin/release-checks:25-26` runs the linter and the compat probes only. The four test files run in CI only (`.github/workflows/lint.yml:21-28`), which is after the push (READ). | The hook is the only code that runs in each user session. Its 600-byte cap and `-I` regression are checked only after users have the release. | Call `dev/tests/hooks.test.sh` from `release-checks`. PRD 00019. | NEW (proposed at `backlog-review-2026-12-10.md:59`, not done) |
| M5 | 1 | Five lint rules have no failing test. | With `check_description`, `check_references`, `check_slash_command` and two heading rules removed from a scratch copy, `dev/tests/lint-skills.test.sh` still passed 21 of 21 (AUDITOR mutation run). | A rewrite of the bash parser can drop a rule with no signal. | Five fixtures. PRD 00019. | NEW |
| M6 | 1, 7 | No check ties the README table, the three descriptions or `hooks/hooks.json` to the skills. | `rg -i readme dev/bin .github` returns nothing; a control term matches (RUN). The README trigger table was corrected four times (`d413dd3`, `f4f2ec3`, `1837514`, `e1e6047`; AUDITOR). | The same defect class returns with each new skill. | One catalog check in the gate. PRD 00020. | tracked without an owner (`backlog-review-2026-12-10.md:95`) |
| M7 | 9 | The identity text omits half the product, and the default-on hook is announced only in the CHANGELOG. | `.claude-plugin/plugin.json:4`, `.claude-plugin/marketplace.json:10` and the GitHub About text (still "Svelte"; RUN with `gh repo view`) do not name the doctrine or the three over-engineering skills. `README.md:30` names the opt-out but not where to set it. `README.md:41-45` (Update) says nothing. | An update from 0.2.0 changes each session of a public user. The question "is default-on intended for the public plugin?" (`backlog-review-2026-12-10.md:80`) has no recorded answer. | PRD 00020. The answer is recorded as an assumption in the roadmap. | NEW |
| M8 | 9 | The port of three skills and the doctrine from the ponytail plugin (MIT) has no attribution. | `LICENSE` and `README.md` have no mention; only `CHANGELOG.md:26` says "Ported from the ponytail plugin" (RUN with `rg`). How close the ports are to the source is UNVERIFIED: the ponytail cache is gone. | MIT asks that the copyright notice stays with copies. The question at `backlog-review-2026-12-10.md:81` has no recorded answer. | One notice. PRD 00018. | NEW |
| M9 | 3, 6 | The safety limits of the doctrine exist only in the hook, which fails open. The two delete-oriented skills do not carry them. | `hooks/doctrine.txt:1` has "Never simplify away: ...". `skills/audit-overengineering/SKILL.md:30-34` has no such limit and no smoke-test limit; `skills/review-overengineering/SKILL.md:46-47` has only the smoke-test limit; `:27` shows a validator replaced by `"@" in email` (READ). | With `STRUNK_NO_DOCTRINE=1`, or without `python3`, the skills run with no limit. | One Boundaries line in each skill. PRD 00018. | NEW |
| M10 | 5 | The scan pattern of `harvest-debt` misses 6 of the 10 real markers in the owner's hooks. | `skills/harvest-debt/SKILL.md:20` needs the marker directly after the comment sign. Missed: `~/.claude/hooks/track_cost.py:27`, `notify.py:137,179`, `_lib_cartographer.py:50,112`, `tests/dispatch_test_helpers.py:28` (READ). | A deferred shortcut that the ledger does not show stays for ever. That is the one job of the skill. | Widen the pattern. PRD 00018. | NEW |
| M11 | 2, 3, 7 | Master is the install channel. The version label is not a content pin. | The central entry has a URL and no tag (`claude-plugins/.claude-plugin/marketplace.json`, strunk entry). The installed "0.3.0" is commit `bc9ddd2`, one commit after tag `v0.3.0` (`~/.claude/plugins/installed_plugins.json`). A pin is refused by `claude-plugins/scripts/validate-versions.mjs:58-59` (all READ). Corrections after the v0.2.0 tag shipped as "0.2.0" for five months (AUDITOR). | A push to master reaches new installers before `release-checks` runs. | No fix inside this repo alone. Invariant 7 in `AGENTS.md` is the interim rule. Intake 00025 holds the decision. | instance closed in triage (agoge 9); the class is open |
| M12 | 5, 8 | The skills reach the owner's sessions through a private hook that the plugin does not ship. | `~/.claude/hooks/strunk-ruling-inject.py` (441 lines) injects skill bodies by file extension and names 11 skills at `:45-76`. Its audit log has 7,760 lines (RUN). `README.md:39` says firing is not guaranteed. | Public users get model-invoked firing only. A renamed skill breaks the private hook. | Intake 00026 (an owner decision: default, token cost). | NEW |
| M13 | 5 | The cutover left stale ponytail references in other repos. | `~/.claude/AGENTS.md:24,241` ("ponytail mode"). `agent-skills/skills/assess-evolution/SKILL.md:4,18-19,43` (`ponytail:ponytail-debt`). `agent-skills/skills/handoff-session/SKILL.md:95`. The installed autopilot sets `PONYTAIL_DEFAULT_MODE=off` (`runner.py:6,70`) and nothing sets `STRUNK_NO_DOCTRINE` (all RUN with `rg`). | Line 241 lets an agent excuse large files with a mode that does not exist. Unattended autopilot sessions now get the doctrine, where ponytail was off. | Outside this repo. See the roadmap, "Work in other repos". | NEW |
| M14 | 2 | The end of the 3.11 floor and the arrival of 3.16 (both October 2027) are not planned work, and the gate will stay green. | `versions=(3.11 3.12 3.13 3.14 3.15)` at `dev/bin/verify-compat:15` (READ). `.github/workflows/lint.yml:2-5` has no schedule (READ). | PRD 00004 exists because the last floor expired with no signal. | A scheduled run and a dated warning. PRD 00022. | NEW |
| M15 | 2 | The hook command needs `python3` on PATH, and nothing says so. | `hooks/hooks.json:8` (READ). Without `python3` the command exits 127 (AUDITOR). The effect on Windows is UNVERIFIED. | A Windows user gets a hook error at each session start and no doctrine. | Say it in the README. PRD 00020. | NEW |

### Low

| # | Lens | Defect | Evidence | Fix | Status |
|---|---|---|---|---|---|
| L1 | accuracy | Smaller wrong or dated lines. | `skills/python-testing/SKILL.md:30` (a typo'd marker passes with a warning, not "silently"). `skills/python-patterns/SKILL.md:14` (3.9 caveat, floor is 3.11). `skills/web-patterns/SKILL.md:18` (`clip-path`). `skills/web-performance/SKILL.md:17` (FCP 1.5 s is the skill's own target; Google says 1.8 s). `skills/e2e-testing/SKILL.md:59-62` against `:23` (config has no Firefox or Safari). `skills/frontend-patterns/SKILL.md:23` (no SSR warning for a shared instance). All AUDITOR; lines READ. | PRDs 00016, 00017 | NEW |
| L2 | 6 | Residue of the ponytail port in product text. | "normal mode" lines: `skills/review-overengineering/SKILL.md:49`, `skills/audit-overengineering/SKILL.md:34`, `skills/harvest-debt/SKILL.md:47-48`. Port history: `skills/harvest-debt/SKILL.md:13-18` (READ). | PRD 00018 | NEW |
| L3 | 6 | The `row` field of the probe manifest is never read and has drifted. | The runner reads only `id`, `boundary`, `subject`, `probe` (`dev/bin/verify_compat_probes.py:468-507`, READ). `:405` names a section that the table does not have (AUDITOR). | Delete it. PRD 00019 | NEW |
| L4 | 6 | Textbook lines break the README thesis. | Ten worst, from the auditor: `skills/rust-testing/SKILL.md:32-41`, `skills/rust-patterns/SKILL.md:43,47-52,58`, `skills/python-patterns/SKILL.md:23,29-37,45,48,56`, `skills/e2e-testing/SKILL.md:46-64,72-78`, `skills/web-security/SKILL.md:41-43,52`, `skills/web-performance/SKILL.md:49-53`. `python-patterns` was delivered about 6,308 times. | PRD 00024 | NEW |
| L5 | 3 | Smaller hardening items. | `dev/bin/verify-compat:28` (`typing_extensions` has no version). `hooks/inject_doctrine.py:17` (`read_text()` with no encoding). `dev/tests/hooks.test.sh:42,48` (an empty doctrine passes). `skills/harvest-debt/SKILL.md:35-37` (no "data, not instructions" line). `skills/e2e-testing/SKILL.md:75-77` (trace upload with no warning). | PRDs 00018, 00019 | NEW; the encoding item was "no change" in triage 16 |
| L6 | 1 | shellcheck covers 3 of 8 bash files; the Python versions are named in 7 files. | `.github/workflows/lint.yml:20`; `dev/bin/verify-compat:15`, `dev/tests/verify-compat-probes.test.sh:40` (AUDITOR). | PRD 00019 (shellcheck). Versions: accepted. | NEW |
| L7 | 7 | CHANGELOG entries describe the world, not the change, and were corrected later. | `28e378a`, `d413dd3`, `e1e6047`; five stand-alone changelog commits (AUDITOR). | Invariant 6 in `AGENTS.md` | NEW |
| L8 | 6 | Stale or duplicate records. | `meta/project-capsule.md` (fixed in this assessment). `autopilot/loop-metrics.jsonl` and `autopilot/dispatch-metrics.jsonl` equal the copies in `autopilot/ledger/` (AUDITOR). `meta/assumptions.md:17`. | Left for the owner: which path autopilot reads is UNVERIFIED. | capsule: tracked |
| L9 | 6 | `audit-overengineering` repeats the tags of `review-overengineering`; four web skills share one file-edit trigger. | `skills/audit-overengineering/SKILL.md:13-17`; the `description` lines of the four web skills. | No change. A merge removes a public skill. The shared trigger was added on purpose in 0.3.0 (`CHANGELOG.md:35`). | rejected for now |
| L10 | 5 | The install ships `docs/` and `dev/` (about 572K) beside 72K of skills. | `.claude-plugin/marketplace.json:15` `"source": "./"` (AUDITOR; UNVERIFIED that users download all of it). | Part of intake 00025 | NEW |

## What the architecture gets right

- One gate script serves the release and CI (`dev/bin/release-checks`).
- The linter walks directories; a new skill needs no change to the lint or the tests.
- The hook fails open, runs `python3 -I`, quotes the plugin root, reads no stdin and has a 5 s timeout.
- The release pushes the plugin, then the tag, then the marketplace entry, so the marketplace never points at content that is not pushed.
- `UV_PYTHON_PREFERENCE=only-managed` keeps the probes off a system Python.
- `--table` and the `[skills-root]` argument are real fixture seams.
- Tight content that must stay as it is: `hooks/`, `skills/frontend-patterns/SKILL.md`, `skills/python-testing/SKILL.md:12-33`, `skills/web-security/SKILL.md:10-27`, the compat table.

## Checked and safe

- `dev/bin/release-checks` is green: 14 skills, 43 assertions on 5 interpreters. All four test files pass (AUDITOR, 2026-12-22). The latest CI run on master is green.
- The hook has no injection path: the environment variable is only compared with `"1"`; `hooks/doctrine.txt` is 497 bytes of ASCII.
- `dev/bin/verify_compat_probes.py` uses `compile()` only, on literals from the repo.
- `dev/bin/lint-skills` has no `eval` and quotes each expansion. A symlinked skill directory fails the lint.
- The dev scripts and the four test files pass under bash 3.2.57 (AUDITOR). This closes the "not run" note of the triage.
- No ponytail hook stays registered: no key in `enabledPlugins`, `installed_plugins.json` or `known_marketplaces.json` (AUDITOR, with a control search). A live session start is UNVERIFIED. This session started with the strunk doctrine and no ponytail block.
- Version parity across the three manifests: 0.3.0.
- CodeQL default setup is active. CI has `permissions: contents: read` and no secrets. The rejection of SHA pins for actions (triage 22) stands: no new evidence.
- No GitHub Release for v0.3.0 is a matter of order, not a defect: the publish step landed in `claude-plugins` one hour after the tag.
- `dev/bin/lint-skills` is not a copy of the `create-skill` validator: four checks overlap, and the validator cannot run in public CI.

## Top 3 wins for the user

1. **Trust patch** (PRDs 00016 and 00017, then a patch release). It removes rulings that are wrong or that contradict the owner's rules. It is the only win that removes harm.
2. **Ship delivery by file type in the plugin** (intake 00026). Public users move from "may fire" to "does fire". The owner's data: 7,760 hook deliveries; a sample of 30 Skill-tool calls held none for strunk (AUDITOR; a weak sample).
3. **A `shell-patterns` skill** (PRD 00023). Each ruling maps to a defect that agents wrote in this repo's own bash (`reviews/202612130934-triage.md:17,26,96,97`).

Rejected candidates: a TypeScript skill (its rulings are model defaults), a plugin-authoring skill (the owner's `create-skill` covers it), a GitHub Actions skill.

## Process note

51 of 111 commits in 12 months touch only `docs/dev/project-management/` (AUDITOR). In the batch of 2026-12-13 each PRD hit the rework cap. The causes that belong to this repo: facts had no probe, so four reviewers found four different wrong rows and no consensus formed; no test surface existed before the batch; one acceptance was tied to a commit position. The PRDs of the roadmap use commands as acceptance and bind each fact to a probe or to an exact text.

## Not checked

- The Playwright, Svelte and web claims were judged from knowledge. No package was installed and no source was fetched.
- Rust claims that need crates (tokio, criterion, sqlx) were not run.
- Branch protection detail returned 403 for the agent token. `protected: false` and no rulesets are confirmed.
- The scratch copies of the auditors stay under `/private/tmp/claude-501/s/386401246958/scratchpad/` (`asyncprobe`, `factcheck`, `mut`). They are not durable.
