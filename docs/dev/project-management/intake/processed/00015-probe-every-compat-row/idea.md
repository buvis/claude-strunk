# Probe every compat-table row, and the alternatives too

Status: processed, specced as PRD 00015 and PRD 00032. Recorded 2026-12-13.

Source: the triage of batch 202612130934 (`docs/dev/project-management/reviews/202612130934-triage.md`) and the QA report `docs/dev/project-management/audit-results/agoge-2026-12-13.md`, findings 1 and 6. PRD 00007 lists the first item as a nice-to-have.

## Idea

`dev/bin/verify-compat` guards the 42 claims that have a probe. Two gaps stay open:

1. A table row with no probe can be deleted, moved or changed, and the gate stays green. The QA lane reported 44 of 64 single-row deletions as not caught; that number was not confirmed.
   Wanted: on a green run, list the table rows that no assertion names, and fail when a row has neither an assertion nor an entry in an explicit exempt list.
2. The "Alternative" column is not probed. Four alternatives did not work on the 3.11 floor until the triage fixed them by hand (`shutil.rmtree(onexc=)`, `calendar.JANUARY`, `sys.last_exc`, `datetime.fromtimestamp(tz=UTC)`).
   Wanted: for each alternative that is code, run it on the floor version, or mark it "3.N+ only" in the table and check that mark.

## Notes

- `sys.last_exc` exists only after an unhandled exception in an interactive session, so `hasattr` cannot probe it.
- `shutil.rmtree(onexc=)` needs a signature probe (`inspect.signature`); no probe factory does that today.
