# Decision Audit Log: 00015-probe-compat-table-rows-v1

PRD: `00015-probe-compat-table-rows-v1.md`
Started: 2026-12-30T11:49:02Z
Completed: 2026-12-30T11:49:02Z
Autonomous: 13  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: design for 00015 row coverage

**Choice**: chose (section, label) item key, explicit rows per assertion, explicit EXEMPT_ITEMS; 42 new assertions, 20 exemptions

**Rationale**: design review 3/3 dispatches (Kiro claude-opus-5.5 high; codex gpt-6.2-sol, dispatch 3 re-run for engagement); 5 blockers fixed, 0 open. Unresolved non-blockers: code-span subject matching; Linux CI precondition; multi-name rows probed by one name; false 'still works but warns' heading for 4 rows (skills fix needs attended release)

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: plan shape for 00015

**Choice**: 7 tasks from 10 PRD task lines: coverage check, exemptions, wiring and crosscheck cases merged into task 4; the boundary-repoint check folded into task 3's verification

**Rationale**: wiring validate_row_coverage before the probes and exemptions exist would leave intermediate commits with a red real-table check; the boundary task is conditional (only if it breaks)

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: R1 PEP 594 items read from one physical line (3/3, plan step 1 item 1, reproduced)

**Choice**: fix: rework task, parse the whole paragraph in source order with reflow and continuation-line regression cases

**Rationale**: auto-fix: bug against the PRD's own parser rule, no API or data-model change

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: R2 verify_compat_probes.py is 1037 lines, over 800 (2/3, plan step 1 item 3, reproduced)

**Choice**: fix: rework task, split into a sibling module, keep every scratch-copy test effective

**Rationale**: auto-fix: medium, mechanical

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: R3 sweep uses mapfile, fails on /bin/bash 3.2 (2/3, plan step 1 item 2, reproduced)

**Choice**: fix: rework task, bash 3.2 safe read loops, retest under /bin/bash and PATH bash

**Rationale**: auto-fix: medium, mechanical

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: R4 first-cell split duplicated in validate_against_compat_table and parse_table_items (2/3)

**Choice**: fix: one shared helper

**Rationale**: auto-fix: medium, behavior-preserving simplification

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: R19 shellcheck and elapsed time not verified (1/3)

**Choice**: routed to verification: shellcheck dev/tests/sweep-compat-table.test.sh dev/tests/verify-compat-table-crosscheck.test.sh dev/tests/verify-compat-probes.test.sh

**Rationale**: matches checks-1.json entry; runs in the work phase step 7

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: R5-R18, R20 single-voice medium/low findings (15)

**Choice**: discard, appended to the ledger

**Rationale**: single-voice rule; R5, R7, R17, R18 also refuted with evidence in the review file

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: PEP 594 items come from one physical line only: the regex is `^PEP 594 "dead battery" modules: (.*)$` with `re.M`, which never reads past the line break. The PRD says "one label per backticked token in the paragraph that starts `PEP 594 "dead battery" modules:`". So a module added on a wrapped continuation line gets no item and the gate stays green, which is the defect class this PRD exists to close. A reflow of the paragraph also reports false `names no table item` deletions for every module after the break. Read the whole paragraph, up to the next blank line, in source order, and add a crosscheck case for a wrapped line (the worktree plan step 1 already names this, unresolved)

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: The file is 1,037 lines, over the 800-line limit (R13). The new `ASSERTIONS` entries and `EXEMPT_ITEMS` make up most of the growth. Move the item parser, the two validators and `EXEMPT_ITEMS` to a sibling module, keeping the scratch-copy injection tests working (the plan already names this, unresolved)

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: The sweep uses `mapfile` with no "needs bash 4" statement and no version check. That breaks the repo's own shell-patterns ruling (skills/shell-patterns/SKILL.md:28). I ran it under `/bin/bash` (3.2) and it fails at once: `line 25: mapfile: command not found`, exit 127. Replace both `mapfile` calls with `while IFS= read -r` loops, as the other compat tests do to stay bash 3.2 safe

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: Simplification: `validate_against_compat_table` repeats the first-cell split of `parse_table_items` inline (`re.split(r"(?<!\\)\|", text.strip().strip("|"))[0].strip()`). The design's rule is "split and stripped exactly as in `parse_table_items`". Extract `_first_cell(line)` and call it from both places, so the two can never drift

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-30T11:49:02Z

**Decision**: review cycle 2 findings for 00015 (12 rows, all single-voice medium/low)

**Choice**: discarded all 12 to the ledger; converged; tail sweep skipped (no row with 2+ voices)

**Rationale**: cycle 2: no critical/high; each claim verified in session (R1 blind-export false positive, R9 pre-existing at 7988ee7, others fail loud, hypothetical or style); constraint gate exit 0
