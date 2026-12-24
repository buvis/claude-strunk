# Assumption ledger

## PRD 00020-add-catalog-check-v1

### Task 2: Apply the identity text and CHANGELOG entries

- The "Updating from 0.2.x" sentence sits after the command block in the README "Update" section.
- CHANGELOG wording and scopes are the implementor's; the contract gave content only.
- The top-level `description` in `marketplace.json` stays unchanged.
- The README claim that a missing `python3` gives a hook error at session start is copied from the contract and was not tested.

### Task 3: Wire check-catalog into the gate and CI

- The patch-drift test fixture needs a plain X.Y.Z plugin version.
- `release-checks` lets the output of `check-catalog` through.
- The scratch repo copies the real `hooks.json` and `inject_doctrine.py`.
- The row 2 date in `docs/invariants.md` is inline in the "Enforced by" cell.
