# Assumption ledger

## PRD 00007-add-compat-verify-script-v1

### Task 1: Write dev/bin/verify_compat_probes.py with the full assertion manifest

Tess (tests):
- Used the exact matrix `3.11 3.12 3.13 3.14 3.15` (all already cached via `uv` on this machine) rather than trimming to one or two versions, since no download cost applied here.
- For acceptance item 2, interpreted "stdout does NOT report typing-typeis: ok ... in a way that would mask an absence" as "don't assert presence from the `ok` line's existence" and instead asserted the documented overall contract (exit 0, no FAIL lines) on py3.12.
- Treated `uv`'s own non-zero/non-"ok" response to a missing probe file as satisfying the "fails or errors clearly" bar generically, without presuming the eventual real failure mode's exact shape.
- `--no-project` passed on every `uv run` invocation to avoid resolving against this repo's own (nonexistent) Python project config.

Ivan (implementation):
- Used plain dicts (not `NamedTuple`) for `ASSERTIONS` entries per the design's "either is fine" note.
- Treated `removed-*` claim ids as needing present-before/absent-after semantics (opposite of the "added" helpers' semantics), verified against real interpreter behavior for every removed row rather than inferring from naming alone.
- `string.templatelib` modeled as an importability probe, not a `hasattr` probe on `string`, since `import string` alone does not expose it as an attribute (verified empirically on 3.14/3.15).
- Did not add a 34th row beyond the design's 33-row table.
