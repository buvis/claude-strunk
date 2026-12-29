# Decision Audit Log: 00018-harden-overengineering-skills-v2

PRD: `00018-harden-overengineering-skills-v2.md`
Started: 2026-12-29T21:10:56Z
Completed: 2026-12-29T21:10:56Z
Autonomous: 15  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: PRD preflight /root/spec, native Codex gpt-6.3-astra high, read-only

**Choice**: Separate search and ledger checks. Keep release and master outside the feature build.

**Rationale**: PRD 00018 v2 lines 23-28 and 53-61. Backlog review calls for branch work and separate attended release.

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: Design for scan and ledger

**Choice**: Use separate bare and prefixed alternatives in one search. Check four candidates and report one shortcut.

**Rationale**: Both reviewers found no blockers. Inline openers and star bullets need context. See design review log for six observations and two questions.

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: Feature branch and invariant 7

**Choice**: Commit the skill, regression tests and changelog together on feature/00018-harden-overengineering-skills.

**Rationale**: The owner explicitly approved the feature-branch commit. Keep master and release outside this build.

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R2 The skill says the scan covers "a docstring opener at line start", but the regex allows only an `r`/`R` prefix. A line such as `u"""strunk: x"""` or `b"""strunk: x"""` is missed, and the warning mentions only inline openers.

**Choice**: Cycle 1 discarded

**Rationale**: The contract covers plain and raw triple quotes only. Extra prefixes are outside this PRD.

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R3 Phase 0/1 acceptance is unverified, which is why B15 fails. I had no shell tool and got no `## Test gate` block, so `dev/tests/hooks.test.sh` and `dev/bin/release-checks` were not run. I also could not verify fail-on-v1, the task report's four inputs and expected ledger row, or "No other skill changes" (no diff or report seen).

**Choice**: Cycle 1 discarded

**Rationale**: The independent replay, CI and Git checks supply the evidence Blake could not see.

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R4 The bare YAML fixture ends at the colon. Removing `\S` would pass the suite and admit a key followed only by spaces.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R5 The skill claims compact and wrapped notes are found after `/*`, `--`, `*` and docstring openers. The fixtures test compact only after `#` and wrapped only after `//`, so a regex regression in the other forms would pass.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R6 The new rule tells the model to read nearby lines, but the data warning covers only "Marker text". Instructions planted next to a marker are not named as untrusted. The spec says to keep the warning, and widening its wording would still do that.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R7 The new fixture loop already checks `path:line:full text` with a trailing newline. The older `contains "$hits" "$marked:1:"` loop over the eight original fixtures checks a weaker form of the same thing. Moving the eight old paths into the new loop with `:1` gives one loop and a stronger check, and every old case stays.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R8 The rewritten hit rules dropped the sentence that a `ponytail:` hit is legacy debt from before the cutover. The new text says "including legacy notes without a trigger" but no longer says which marker is the legacy one.

**Choice**: Cycle 1 routed to verification

**Rationale**: rg -n "legacy|cutover|ponytail" skills/harvest-debt/SKILL.md identifies ponytail on lines 3, 7 and 35.

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R9 Seven of the new hook checks also pass on the v1 skill: the `.gitignore`, unrelated-label, empty-input, example, release-header and YAML-setting checks, plus the full-line checks on the old positives. They guard against narrowing the scan, not against the old defect.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R10 The fixture copies lines 1-2 of the real `dev/bin/release-checks`. Editing that header fails the hook test with a message about the scan rather than the header.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R11 The `//`, `--` and `#` prefixes can match anywhere on a line, so URLs (`https://strunk:x@h`), CLI flags and Markdown headings become candidates. A leading `*` can match a Markdown bullet.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: R12 The incremental diff also carries master content that belongs to other PRDs: four new backlog PRDs, intake moves, capsule edits and a duplicated dispatch-metrics ledger.

**Choice**: Cycle 1 discarded

**Rationale**: single-voice

### [autonomous] 2026-12-29T21:10:56Z

**Decision**: The text checks do not guard two PRD rules: exclusions apply "even after a comment prefix", and legacy notes without a trigger are kept. Deleting either clause would leave the checks green. Both phrases wrap across lines in the skill, so join the lines before matching.

**Choice**: auto-fixed

**Rationale**: fixed by review-close
