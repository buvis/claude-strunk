# Strunk backlog review, 2026-12-29

Verdict: **NO-GO for an unattended batch.** The 00021 and 00023 builds are reviewed on their branches but their specs are selectable on master. Use the [worktree plan](../plans/next-support-backlog-review.md) to integrate them first.

## Map

| PRD | Template | Lines after review | Subsystems | Depends on | Verdict |
|---|---|---:|---|---|---|
| 00015 | Standard | 166 | Compat probes, matrix evidence | None | READY |
| 00021 | Minimal | 69 | Python rulings and probes | 00016 done | Integrate reviewed build |
| 00023 | Minimal | 62 | Shell EXIT ruling and probes | 00021 first for shared tests | Integrate reviewed build |
| 00025 | Minimal | 80 | Central validator and release script | Target repo | HOLD in Strunk |
| 00026 | Standard | 203 | File-type hook and delivery tests | 00023 v2 integrated | READY when eligible |
| 00032 | Standard | 137 | Compat alternative probes | 00015 integrated | READY when eligible |

## Findings

### Blocking

- **00021 and 00023, D/E.** Phase 0 would re-run both specs on master. Branch tips `3970dad` and `a915dd1` contain their v2 done records and cycle 2 reviews. Dry merges against `fbbf3f7` found conflicts in the Autopilot logs and project capsule. Rebuilds would duplicate work and leave reviewed branches to reconcile. The plan makes integration current and orders Python before shell because both edit `dev/tests/rulings.test.sh`.
- **00025, B/D.** The target is explicitly `buvis/claude-plugins`. Its scripts exist at `899625a`. Strunk's selector has no repo switch and grounding flagged 19 symbols in the wrong checkout. Hold it here and run the target workflow there. Task 0.1 also filtered before Task 0.2 supplied any pin tests. Node 26 ran all 14 baseline tests with the option after the filename. The held spec puts the option first and assigns the behavioral check to Task 0.2.
- **00026, B/E/H.** Phase 0 allowed a smaller extension map when the shell fix was missing, dropping a discovery must-have. Eligibility now waits for 00023 v2. Hook code, registration and their executable acceptance test share one task, so acceptance can run at the end of Phase 1.
- **00032, C/G.** Alternative extraction attached one cell mark to multiple spans. The real rmtree cell marks `onexc` and also contains the 3.11 fallback `onerror=`. The revised extractor contract binds the mark to the marked span and tests the fallback. The manifest and validator now share a task so its acceptance exercises both.

### Non-blocking

- **00015, A/C.** The baseline output and closeout now have a module and named destination. Acceptance identifies the revision measured before edits. The reviewed discovery requires a dated skill stamp. The spec writes evidence at a known path, and the plan applies the stamp with the attended release.
- **00026, D.** The host reference documents the subagent IDs, plugin storage and PreToolUse context. MultiEdit is absent from the current hook reference. Preserve the recorded contract for any matching host event and cover it with a fixture. Live host delivery was outside this review. [Claude Code hooks reference](https://code.claude.com/docs/en/hooks)

### Questions

None. The discovery decisions and existing builds set the scope.

## Reshapes

Park 00025 in Strunk and preserve its ID here. Allocate its destination ID from the target repo when delivered. Keep the two compat stages separate because 00032 consumes the item identity from 00015. Keep 00026 together because state, registration and the shipped command tests share one contract.

## Gaps

The completed work leaves attended checks for the central tag pin and owner migration. The plan records both. Invariant 7 changes after install and update probes confirm the central pin. The direct install rule stays in force.

## End state after this batch

Python rulings have probes, shell delivery uses the corrected EXIT ruling, and the compatibility gate accounts for rows and alternatives. The plugin delivers file-type guidance, and central installs select the release tag. The owner migration closes duplicate delivery from the private hook.

## Frontmatter tuning

| PRD | Suggestion | Why |
|---|---|---|
| 00015, 00026, 00032 | Keep the Opus floor and normal design | Row identity, concurrent delivery state and runtime alternative contracts need design review. |
| 00025 | Recheck the Sonnet floor and design skip in the target repo | The spec pins existing paths and messages. The per-task classifier can still raise a contract edit to Opus. |

## Decisions applied

- Reviewer, 00021 and 00023. Reuse the branch builds. Leave their backlog paths intact until integration so their existing lifecycle moves can merge.
- Reviewer, 00025. Move the spec to hold and fix acceptance. The target repo owns execution.
- Reviewer, 00015. Use the baseline record for exemption evidence and the plan for the attended stamp. The plan supersedes the proposed separate intake note.
- Reviewer, 00026. Gate on the 00023 done record and verify its corrected line. Keep all mapped extensions and the complete test suite.
- Reviewer, 00032. Keep its tested 00015 eligibility, independent floor probes and exact span rules.

## Verification

Reviewed all six PRDs with lenses A through H and the source discoveries. No duplicate PRD IDs or stray backlog files. There is no WIP directory. Backlog grounding has zero missing, unresolved or unverified rows. The citation checker reports three references to the baseline record that 00015 creates. The installed selector chooses 00015 and skips 00026 and 00032 when their prerequisite records are absent.

The largest spec is near 200 lines. Estimates span 72K to 81K against the 150K budget, using the existing cited files, twice the spec size and the 55K overhead. A generated plan still estimates each task and classifies its tier. No PRD implementation, release or live hook smoke test ran during this review.

The baseline Strunk release gate passed on `fbbf3f7`. It ran 43 assertions on each of five interpreters, 40 hook checks and 90 ruling checks, with zero failures and no reported ruling skips.
