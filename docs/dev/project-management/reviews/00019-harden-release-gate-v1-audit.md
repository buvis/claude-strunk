# Decision Audit Log: 00019-harden-release-gate-v1

PRD: `00019-harden-release-gate-v1.md`
Started: 2026-12-24T14:38:54Z
Completed: 2026-12-24T14:38:54Z
Autonomous: 5  |  Deferred: 0  |  Doubts: 0

### [autonomous] 2026-12-24T14:38:54Z

**Decision**: Nothing tests that release-checks runs rulings.test.sh: deleting dev/bin/release-checks:29 leaves every lint-skills.test.sh case passing, because only the hooks stub is ever made to fail. Add a failing-stub case for rulings.test.sh like the hooks one, and name both new gates in the header comment at dev/tests/lint-skills.test.sh:3-4

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T14:38:54Z

**Decision**: CI now runs hooks.test.sh and rulings.test.sh twice: once inside release-checks (lint.yml:18) and again in their own steps. Delete the two steps at lint.yml:27-30 and add the hook and ruling tests to the step name at lint.yml:17

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T14:38:54Z

**Decision**: README still says the pre-release checks need only jq and uv. They now run the hook and ruling tests, which also need rg and python3, so update the sentence

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T14:38:54Z

**Decision**: hooks.test.sh now runs in the release gate on the owner's machine, but its first hook run inherits STRUNK_NO_DOCTRINE. With the documented opt-out exported, the hook prints nothing and the release is blocked. Unset the variable at the top of the test (the opt-out case at line 44 sets it itself)

**Choice**: auto-fixed

**Rationale**: fixed by review-close

### [autonomous] 2026-12-24T14:38:54Z

**Decision**: The matrix comment says the test uses the same typing_extensions flags as dev/bin/verify-compat. The driver now pins ==4.16.0 and the test (line 57) does not, so the comment is false and the test can exercise a different helper version than the gate. Pin the test too or correct the comment

**Choice**: auto-fixed

**Rationale**: fixed by review-close
