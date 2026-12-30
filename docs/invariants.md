# Invariants and their status

The rules are in `AGENTS.md`, section "Invariants". This file says which of them a check enforces today and which are gaps. Update a row when its PRD is done.

Status on 2026-12-22 (v0.3.0, commit `e02e37f`):

| # | Invariant | Status | Enforced by | Gap and its PRD |
|---|---|---|---|---|
| 1 | A fact has a check | partly | `dev/bin/verify-compat` (43 probes for the compat table); `dev/bin/lint-skills` (age of `facts checked` stamps, for facts no probe can reach) | 13 skills have no probe: PRD 00016 (first probes), PRD 00021 (Python rulings). Compat rows with no probe: intake 00015. |
| 2 | A fact has one home | partly | `dev/bin/release-checks` compares the version of the two manifests; `dev/bin/check-catalog`, run by it, compares the README table, the manifest descriptions and the hook file with the repo (2026-12-24) | Copies outside this repo: `buvis/agent-skills`, the central marketplace, the GitHub description. See the roadmap. |
| 3 | Skills do not contradict each other or the doctrine | gap | review only | Known conflicts: PRD 00016 (coverage, TDD), PRD 00017 (Svelte). No check will exist after them: it stays a review rule. |
| 4 | A skill does not rely on the hook | gap | review only | PRD 00018 puts the limits into the two delete-oriented skills. |
| 5 | Nothing is thinned by judgement | rule | review of the PRD text | PRD 00024 is the first PRD written to this rule. |
| 6 | The CHANGELOG entry is in the commit of the change | partly | the release script refuses an empty `[Unreleased]` section | Nothing checks that the entry is in the same commit. It stays a review rule. |
| 7 | Master is live | gap | nothing | Intake 00025 (a decision for the owner). Until then the rule in `AGENTS.md` is the only guard. |
| 8 | The release is attended | holds | the release script needs a clean tree and a person; no PRD has a release task | - |
| 9 | Hooks are Python, isolated, fail open; the doctrine is small ASCII | holds | `dev/tests/hooks.test.sh` (isolated mode, fail open, doctrine size and ASCII) for `hooks/inject_doctrine.py`; `dev/tests/delivery.test.sh` (isolated mode, fail open, mapping, once per agent, concurrency, retries, opt-out, Python 3.9) for `hooks/deliver_rulings.py`; both run by `dev/bin/release-checks` | - |

How the gaps were found: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`.
