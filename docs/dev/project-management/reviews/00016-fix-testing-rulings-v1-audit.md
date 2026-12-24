# Decision Audit Log: 00016-fix-testing-rulings-v1

PRD: `00016-fix-testing-rulings-v1.md`
Started: 2026-12-24T13:05:01Z
Completed: 2026-12-24T13:05:01Z
Autonomous: 5  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-24T13:05:01Z

**Decision**: The `--strict-markers` check accepts any non-zero exit, so a usage error or a uv failure on that call also counts as a pass. It matches the PRD wording, but capturing the output and also asserting that it names `slowx` would bind the failure to the marker

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T13:05:01Z

**Decision**: The header says "Needs uv and rg", but the script never calls rg because the text checks use bash substring matching (the PRD named `rg -F`, and the behaviour is the same). Change it to "Needs uv."

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T13:05:01Z

**Decision**: The case 1 probe does not test the ruling "does not run". The body is `assert False`, so `lacks "1 passed"` cannot realistically fail. If strict mode started running unmarked async tests, the output would be `collected 1 item` and `1 failed`, and both case 1 checks would still pass. Keep the PRD checks and add `check "strict mode does not run the coroutine" contains "$unmarked_out" "async def functions are not natively supported"`

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T13:05:01Z

**Decision**: The frontmatter description still says "Covers TDD", but this diff removed the only TDD ruling from the body. The PRD limited edits to the named lines, so drop "TDD" as a follow-up

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T13:05:01Z

**Decision**: The CHANGELOG says the test "fails rather than being silently skipped", but the old ruling said "silently not collected". Use that wording so the entry describes the actual correction

**Choice**: auto-fixed

**Rationale**: fixed by review-close
