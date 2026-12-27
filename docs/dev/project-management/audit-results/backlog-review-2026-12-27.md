# Backlog review - claude-strunk - 2026-12-27

Verdict: GO for the revised queue, zero blocking findings open. Three PRDs stalled in batch 202612241334 at or before review. Seven generated triage records describe those same stalls.

## Map

| # | PRD | Template | Lines | Subsystems | Depends on | Verdict |
|---|---|---|---|---|---|---|
| 00018 | harden-overengineering-skills | minimal | 61 | harvest-debt, hook tests | none | READY |
| 00021 | probe-python-rulings | minimal | 69 | Python skills, ruling tests | 00016 done | READY |
| 00023 | add-shell-patterns-skill | minimal | 62 | shell-patterns, ruling tests | 00016 done | READY |

## Findings

### Blocking

- 00018 D/H. Phase 0 expects two missing hits. Both already pass. Review 2 R1-R5 and Agoge 3-6 show the real failures. The scan matches the release gate header, misses quoted docstring openers, compact or wrapped comments and block continuations. Replaying v1 would stall at its first test.
- 00021 C/D. Must have permits a short phrase. The design helper accepts an appended contradiction. Its later whole-line correction never passed design review. The design also names the bare-except and generator examples removed by 00024. Planning from that contract would bind tests to absent lines.
- 00023 B/D. Phase 0 assumes the skill is absent. Review 2 R1-R3 found a false success, cleanup of an inherited path and a missing locale proof. Starting from the old contract would repeat the review failure.
- 00025 through 00031 A/E/F. Each Phase 0 task is triage only. Moving those files unchanged would queue seven empty jobs. Stub IDs 00025 and 00026 also overlap unrelated intake reservations.

### Non-blocking

- 00021 and 00023 E. Both edit the same script. Separate the Python and shell sections and locate tests by name as lines move.
- 00023 G. Review 2 also found a missing skip count, a weak array text check and an environment-dependent unbound-variable test. Keep these with the shell cases.
- The CI ShellCheck step failed on the literal Ruff command at `dev/tests/rulings.test.sh:325` on 9567ff0. The release gate passed that revision.

### Questions

None. The reviews, tests and current files settle the scope. No discovery document or active work in progress.

## Reshapes

Keep the three work units in roadmap order. Replace their specs with v2 under the same numbers. The old specs and design history remain available at 9567ff0. The source ledger is [batch 202612241334](../autopilot/deferred/202612241334-deferred.json).

## Gaps

A backlog revision does not fix a live ruling. Run the work on a branch. The attended release remains separate under AGENTS.md rules 7 and 8.

## End state after this batch

Harvest distinguishes candidates from debt, Python checks bind facts to the current text, and shell advice preserves exit status without deleting inherited paths.

## Frontmatter tuning

| PRD | Suggestion | Why |
|---|---|---|
| 00018, 00021, 00023 | Keep the Opus floor and normal design review | Each needs a new predicate or an equivalence check. Keep the existing review caps. |

## Decisions applied

- Reviewer, 00018. Folded 00025 through 00027 into the scan and ledger correction. Replaying all of v1 would demand failures from passing fixtures. Narrowing the wording alone would leave real debt invisible.
- Reviewer, 00021. Required complete lines and contiguous blocks in a fresh design. On the strict-markers line, a substring check accepted both prefixed and suffixed text. Whole-line matching rejected both. Removed stale design assumptions after 00024. With only F selected, the current Ruff command left imports unsorted. Extending the selection with I sorted them.
- Reviewer, 00023. Folded 00028 through 00030 into the EXIT correction. On Bash 3.2 and 5.3, both a final negation and a failing AND list returned 1 alone, 0 with the flag and 1 when the status was saved first. The reproduction omitted cleanup. The revised task tests ownership with a print-only stand-in. Dropping the guard would reopen the unbound-variable failure.
- Reviewer, 00031. Closed with [the missing locale and local-variable evidence](../prds/done/00031-triage-r3-the-replacement-locale-assertion-can-v1.md). No new implementation job.
- Reviewer, shared tests. Kept the Python and shell work separate and ordered. Fixed SC2016 in 3fef7b2 with the quoting already used by adjacent checks. Removing the Markdown backticks in a scratch copy still failed the assertion. No suppression or new gate.

## Verification

Applied lenses A through H. The installed Autopilot selector picked 00018 without skips. All three route to full design review. The largest estimate was below 70k of 150k tokens using all existing named files and twice the PRD size for the spec and task description. The generated plan will supply the actual task sizes.

Each of the seven qualifying ledger keys has one owner. Replaying stub creation in a scratch copy produced zero files. The link and grounding checks found no blocking or unverified backlog references. The earlier decisions from 2026-12-10 stand. No waiver, release or implementation run.
