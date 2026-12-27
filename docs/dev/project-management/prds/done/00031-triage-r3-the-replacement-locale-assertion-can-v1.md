---
catchup: skip
design: skip
ledger: deferred/202612241334-deferred.json
ledger_key: 8a895fa1f6f2
source_prd: 00023-add-shell-patterns-skill-v1.md
severity: high
---

# Verify the sixth shell probe inversion

Closed 2026-12-27 against 9567ff0. The first five failure lines are in [review 1](../../reviews/00023-add-shell-patterns-skill-v1-review-1.md). This closes R3 in [review 2](../../reviews/00023-add-shell-patterns-skill-v1-review-2.md) and the missing inversion in the batch ledger.

## Evidence

- [x] In a scratch copy of `dev/tests/rulings.test.sh`, invert only the UTF-8 comparison at line 231. Run the script with the en_US.UTF-8 locale available. It exited 1.

```text
FAIL: sort under en_US.UTF-8 puts a before B
rulings.test.sh: 89 passed, 1 failed, 0 skipped
```

- [x] Restore the comparison. Separately remove only the unset of local_dir from the print-only fixture for review 2 R12. The script exited 1.

```text
FAIL: an EXIT trap that names a function's local fails under set -u once the function returns
FAIL: that trap finds the local unbound
FAIL: the fixture unsets an inherited local_dir before its trap runs
rulings.test.sh: 87 passed, 3 failed, 0 skipped
```

- [x] Restore the file. The script reported `90 passed, 0 failed, 0 skipped`. The release gate passed again after the ShellCheck quoting fix in 3fef7b2.

PRD 00023 v2 owns the separate status and cleanup defects. This record closes only the test evidence.
