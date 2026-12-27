# Evolution roadmap - claude-strunk - 2026-12-22

This file is the ordering authority for the work that the assessment of 2026-12-22 found. Findings: `evolution-assessment-2026-12-22.md` in this directory.

## How the order works

The autopilot takes the lowest PRD number in `docs/dev/project-management/prds/backlog/` first. So the PRD number is the execution order. No PRD depends on a higher number. Intake items are not picked by the autopilot: they wait for a person.

Root cause behind most findings: a fact is written by hand in several places, and at most one place has a check. Phase P2 gives the facts their checks. P0 and P1 come first because wrong rulings reach sessions each day.

## Remaining work after batch 202612241334

On 2026-12-27 the [backlog review](backlog-review-2026-12-27.md) returned three revised PRDs to the queue. Run 00018 v2 (harvest scan and ledger), 00021 v2 (Python probes), then 00023 v2 (EXIT trap). The v1 safety limits and shell skill already exist. The table below describes the original batch. The release stays attended.

## PRDs

| # | PRD | Phase | Findings | Depends on | Size |
|---|---|---|---|---|---|
| 00016 | fix-testing-rulings | P0 stop the harm | H1, M2, L1 | none | 5 skill files, 1 new test file |
| 00017 | fix-web-rulings | P0 stop the harm | M1, M3, L1, L5 | 00016 (test file) | 6 skill files |
| 00018 | harden-overengineering-skills | P1 correctness | M8, M9, M10, L2, L5 | none | 3 skill files, README, 1 test file |
| 00019 | harden-release-gate | P2 leverage | M4, M5, L3, L5, L6 | 00016 (test file) | gate, tests, hook, probes |
| 00020 | add-catalog-check | P2 leverage | M6, M7, M15 | none | 1 new script, 1 new test, README, manifests |
| 00021 | probe-python-rulings | P2 leverage | H1 | 00016 | 1 test file, 3 skill files if a fact is false |
| 00022 | add-scheduled-run-and-freshness | P2 leverage | M14 | none | workflow, 2 scripts, 4 stamps |
| 00023 | add-shell-patterns-skill | P3 enablement | win 3 | 00016; uses 00020 and 00021 if present | 1 new skill, probes, README |
| 00024 | trim-textbook-rulings | hygiene | L4 | 00021 | 4 skill files |

Check: 00017 needs 00016. 00019 needs 00016. 00021 needs 00016. 00023 needs 00016. 00024 needs 00021. Each dependency has a lower number.

Each PRD has commands as acceptance, cites full paths, and has no release step and no network fetch except the `uv` package downloads that the gate already makes. All nine pass `ground_prd.py` with no blocking row (2026-12-22).

## Release points (attended)

A release is public: it pushes master, a tag and the marketplace entry. No PRD runs one.

Master is the install channel (finding M11). So after a batch, do the release in the same sitting.

1. After 00016 and 00017: `dev/bin/release patch`. This ships the corrected rulings.
2. After 00018: before the release, open `https://github.com/DietrichGebert/ponytail` and compare its copyright line with the Credits section of `README.md`. Correct the section if they differ.
3. After 00018 to 00022: `dev/bin/release patch` (or `minor`, the person's choice: the descriptions change).
4. After 00020: set the GitHub description to the text of the marketplace entry: `gh repo edit buvis/claude-strunk --description "<text>"`. It still says "Svelte" today.
5. After 00023: `dev/bin/release minor` (a new skill).

## Intake (a person decides)

| # | Item | Why it is not a PRD |
|---|---|---|
| 00015 | probe-every-compat-row | Deferred. It deepens the one table that already has probes, and it is the least useful next step for the goal. Direction when it is taken: derive each boundary from the table headings, so the manifest stops being a second copy of the table (86 facts live in both files today). |
| 00025 | decide-install-channel | Three options; the choice changes the shared release script and validator in `buvis/claude-plugins`. |
| 00026 | ship-ruling-delivery-hook | Needs three decisions (default, extension map, opt-out), then `/elicit-requirements`. |

## Inventoried, deferred

Each capability of the goal that has no PRD and no intake item is here, with its reason.

| Capability | Reason |
|---|---|
| Probes for Rust rulings (standard library only) | 1 wrong fact in 16; PRD 00016 fixes it. Take it up when a second wrong Rust ruling is found. CI would need a Rust toolchain step. |
| Probes for Playwright, Svelte and web rulings | They need package installs in CI. PRD 00022 gives those skills a date stamp in place of a probe. |
| An eval that shows each ruling beats the unaided model | No cheap method. PRD 00024 removes the lines that a linter or the compiler already reports. |
| A stated target stack for the lanes | Recorded as an assumption below. |
| Port to other hosts through `buvis/agent-plugins` | The plan is on hold in `buvis/claude-plugins` (`prds/hold/00004`, `00005`). The skills have no Claude-only placeholder, so the port is cheap; the doctrine hook has no portable carrier. |
| Merge `audit-overengineering` into `review-overengineering` | Rejected for now (finding L9): it removes a public skill. |
| Narrow the shared file-edit trigger of the four web skills | Rejected for now (finding L9): the trigger was added on purpose in 0.3.0. Intake 00026 decides the delivery map. |
| Duplicate autopilot metric files, `meta/assumptions.md` | Left as they are (finding L8). Which path the autopilot reads was not confirmed. |

## Work in other repos

This roadmap does not change another repo. Each line is a proposal for the owner of that repo's backlog.

| Repo | Change | Finding |
|---|---|---|
| `buvis/agent-skills` | Resync the 11 compatibility copies of the strunk skills, or generate them from the installed plugin, and add a drift check. Four copies are stale today (`web-security`, `check-python-compat`, `python-testing`, `rust-testing`). | H2 |
| `buvis/agent-skills` | `skills/assess-evolution/SKILL.md:4,18-19,43`: `ponytail:ponytail-debt` becomes `strunk:harvest-debt`; the fallback becomes `rg -n "(strunk|ponytail):"`. `skills/handoff-session/SKILL.md:95`: drop the `/ponytail full` example. | M13 |
| `~/.claude` (dotfiles) | `AGENTS.md:241`: delete the "while ponytail mode is active" sentence, or decide that the strunk doctrine wins on file size. `AGENTS.md:24`: "ponytail" becomes "strunk's doctrine". | M13 |
| `~/.claude` (dotfiles) | `settings.json`: one `autoMode.environment` entry names a ponytail path that is gone. The plugin cache keeps `strunk/0.2.0` and two empty ponytail data directories. | M13 |
| `buvis/agent-plugins` (autopilot) | The installed autopilot 0.10.0 sets `PONYTAIL_DEFAULT_MODE=off`, which nothing reads now. Decide if unattended sessions get the strunk doctrine; if not, set `STRUNK_NO_DOCTRINE=1` there. | M13 |
| `buvis/claude-plugins` | The central description of strunk does not name the doctrine. Intake 00025 (install channel) belongs here. | M7, M11 |

## Downstream deletion ledger

What each change lets a consumer delete.

| Change | Consumer | Removed |
|---|---|---|
| Intake 00026 (ship delivery in the plugin) | `~/.claude/hooks/strunk-ruling-inject.py`, its test, its route in `dispatch.py` | about 2,460 lines, the cache glob, the name-drift test |
| Port to `agent-plugins`, or generated copies | `buvis/agent-skills`: 11 copied skill directories and their `.braidignore` lines | 11 directories; 4 stale copies today |
| PRD 00018 (wider harvest pattern) | the owner's repos | 6 of 10 markers in `~/.claude/hooks` become visible; 2 of 31 in other repos |
| PRD 00024 (trim) | each session that gets `python-patterns` | about 15 lines on each of about 6,300 deliveries in 5 months |
| Cutover cleanup in other repos | `~/.claude/AGENTS.md`, `agent-skills`, autopilot | 2 rule lines, 5 references, 1 dead variable |

## Assumptions the owner can change

1. **The doctrine stays on by default for public users.** v0.3.0 shipped it so, and the question from the backlog review of 2026-12-10 has no recorded answer. PRD 00020 announces it in the descriptions and the README. To change it: make the hook opt-in and edit PRD 00020 before it runs.
2. **The owner's testing rules become the plugin's rulings** (no blanket coverage number, no TDD mandate, `ruff` alone). PRDs 00016 and 00024 apply them. The plugin is the released home of those rules, so they must agree.
3. **Target stack for lanes:** Python, Rust, Svelte and web, shell. No TypeScript-proper, plugin-authoring or GitHub Actions lane (rejected in the assessment).
4. **The goal** in `AGENTS.md` is inferred. Edit it there.
