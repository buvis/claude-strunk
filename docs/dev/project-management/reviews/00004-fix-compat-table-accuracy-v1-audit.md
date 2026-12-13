# Decision Audit Log: 00004-fix-compat-table-accuracy-v1

PRD: `00004-fix-compat-table-accuracy-v1.md`
Started: 2026-12-13T10:27:51Z
Completed: 2026-12-13T10:27:51Z
Autonomous: 8  |  Deferred: 10  |  Doubts: 0

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: Design approach for 00004: full floor raise (3.10->3.11-3.15) plus bounded Appendix fixes S1,S4,S5,S9, PEP 758, new 3.13/3.15 sections, removed-API gaps

**Choice**: chose option 2 (bounded floor-raise+fix pass matching PRDs no-re-audit constraint) over smallest-diff (leaves expired floor) or full re-audit (scope creep); S1 isinstance row split into its own 3.10|3.11+ table rather than relabeled in place; S4/S5/S9 dispositioned as deletions with no replacement

**Rationale**: 2 Claude + 2 codex review dispatches found and closed 5 blockers total (contradictory S1 instruction, undecided PEP758 placement, missing commit-body-evidence tie-in, S1 wrong table boundary, missing S4/S5/S9 dispositions); 3 non-blockers and 1 question left open for the implementor/planner (re-verify reuse greps, confirm PRD 00008 inactive before commit, label removed-API module-vs-symbol mix, S9 tomli-deletion wording)

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: Design doc S1 disposition (keep isinstance(list[int], type) row in its own 3.10|3.11+ table) conflicted with the PRD literal task text, which says the row is deleted outright since deletion closes S1

**Choice**: Deleted the row entirely per the PRD; also relabeled residual 3.10 wording in surviving 3.12/3.14 section headers/columns (3.10/3.11 alternative -> 3.11 alternative) that the design doc did not spell out line by line

**Rationale**: once the floor is 3.11 the 3.10-vs-3.11 isinstance flip documents no behavior within the 3.11-3.15 span (all return False); the PRD own task-3 rg acceptance check only passes exit 1 with full deletion, verified directly

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: The hard-link replacement reverses the receiver and argument. Replace `existing.link_to(new)` with `new.hardlink_to(existing)` so callers create the link at the intended path.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: `pty.openpty()` returns two file descriptors, while `pty.master_open()` returned a master descriptor and a slave path. Show how to get the path with `os.ttyname(slave_fd)` and close the slave descriptor when the caller only needs its path.

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: Cycle 1 review raised 18 findings: 2 high (probe-confirmed wrong replacement advice for pathlib.Path.link_to and pty.master_open), 9 medium/low content-accuracy items, 6 style/process items, 1 verification-routed item

**Choice**: Created one [D1] rework task for the two 🟠 rows; deferred the nine probe- or API-verified content errors to batch end because review-close refuses a single-voice medium/low as a task; discarded the six single-voice style/process rows to the ledger; routed Bob's VERIFY (disposition table not at HEAD) to the cycle-1 check queue

**Rationale**: The two highs are confirmed defects in the shipped advice (3.11 docstrings show link_to/hardlink_to reverse receiver and argument; 3.13 docstrings show master_open returns a slave path while openpty returns a slave fd). The nine deferrals are real but each single-voiced: cli/review_close.py refuses single_voice_fix, so deferring keeps them durable and visible at batch end instead of discarding verified-wrong documentation on an accuracy PRD

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: Bob VERIFY: the commit-body disposition table sits in 244eee2, not at HEAD, so a literal git log -1 --format=%B does not show S1-S9

**Choice**: routed to verification: git log -1 --format=%B 390441e8413c3ea5d821d14fcb49002bcd321bcc, queued in 00004-fix-compat-table-accuracy-v1-checks-1.json

**Rationale**: Three reviewers agree the content is complete and only the commit it rides in differs from the PRD acceptance command's literal reading; the queued command settles it inside the rework work pass rather than creating a task

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: Cycle 2 review raised 5 findings: 1 high (Blake, commit-record placement of the disposition table) and 4 single-voice medium

**Choice**: Discarded the four single-voice mediums to the ledger; recorded the high as a cap-overflow deferral because cycle 2 is the rework cap, so no further rework pass is allowed

**Rationale**: cap-check reports no regression introduced by the cycle-1 rework; the high is about where already-written commit bodies sit, which further rework cannot fix without rewriting published history

### [autonomous] 2026-12-13T10:27:51Z

**Decision**: Bob's first cycle-2 dispatch resumed the cycle-1 codex thread and returned a review of another PRD's work (dev/bin/lint-skills and friends), none of it in this diff

**Choice**: Rejected that output and re-dispatched Bob once on a fresh codex thread with a correction block; the retry's on-target output is what cycle 2 consolidates

**Rationale**: one-retry budget per reviewer; the resumed thread was poisoned, so the retry dropped --resume-thread

### [deferred] 2026-12-13T10:27:51Z

**Decision**: `ctypes.SetPointerType` row says "the function was a no-op since Python 3.1" and "no replacement needed". A 3.14 probe shows the source is `warnings._deprecated("ctypes.SetPointerType", remove=(3, 15)); pointer.set_type(cls)`, so it does real work. Fix: state it was deprecated and removed in 3.15, and point to `pointer.set_type(cls)`.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: The "Deprecated since" column gives 3.13 for `sqlite3.version`; on 3.12 with `-W error` it raises a DeprecationWarning, so it was deprecated in 3.12.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: Same wrong "Deprecated since 3.13" value for `importlib.abc.ResourceReader`; the 3.12 probe shows the warning.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: The `ImpImporter` alternative drops the original search directory. Use `importlib.machinery.PathFinder.find_spec(name, [directory])` for directory-scoped searches and keep `importlib.util.find_spec(name)` for ordinary lookup.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: The `unittest` row describes only deprecated `assert*` aliases, leaving out `failUnless`, `failIf`, and related aliases. Include both families so the skill catches those removed calls.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: The `locale.resetlocale` replacement hard-codes `LC_ALL`. Preserve the caller's category so a call that resets only `LC_NUMERIC` does not change all locale settings.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: `MappingProxyType` reflects later mutations to its backing dict. Show `MappingProxyType(dict(mapping))` for a read-only snapshot and note that it provides no hashable replacement.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: The heading "Removed in 3.13 (work on 3.11/3.12 but emit warnings there)" now also covers the new rows. `typing.io` raised no warning on 3.12 with `-W error`, so the "emit warnings" claim does not hold for every row.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: CHANGELOG entry claims the `isinstance(list[int], type)` boundary was fixed in the table when the row was deleted as sub-floor.

**Choice**: deferred

**Rationale**: deferred by review-close

### [deferred] 2026-12-13T10:27:51Z

**Decision**: The CHANGELOG entries and disposition table are not in the same commit as the last table change. The CHANGELOG commit is 244eee2. Commit 609108f changed compat-table.md afterwards (link_to/hardlink_to argument order and pty.master_open return shape). The probe evidence for those two rows was not updated and the commit body is empty. HEAD is now a chore(autopilot) commit, so a literal git log -1 --format=%B does not hold the S1-S9 rows.

**Choice**: deferred

**Rationale**: rework cap reached with this finding unresolved
