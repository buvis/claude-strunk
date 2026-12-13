#!/usr/bin/env bash
# Regression tests for the compat-table cross-check in
# dev/bin/verify_compat_probes.py (PRD 00007-add-compat-verify-script-v1,
# rework cycle 1, task 6 finding BOB: "the release gate never reads
# compat-table.md"). Exercises `--check-table-only`, which skips the
# interpreter probe matrix and only runs the cross-check (fast, no `uv`).
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
probes="$repo_root/dev/bin/verify_compat_probes.py"
real_table="$repo_root/skills/check-python-compat/references/compat-table.md"

pass=0
fail=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

# --- 1. the real, unmodified compat table is consistent with the probes ----
if python3 "$probes" --check-table-only >/tmp/vc-crosscheck-clean.out 2>&1; then
  pass=$((pass + 1))
else
  fail_test "the real compat-table.md is consistent with ASSERTIONS (clean exit expected)"
  cat /tmp/vc-crosscheck-clean.out >&2
fi
rm -f /tmp/vc-crosscheck-clean.out

# --- 2. a table-only edit (moving a boundary heading) is caught ------------
scratch_dir=$(mktemp -d)
scratch_table="$scratch_dir/compat-table.md"
cp "$real_table" "$scratch_table"
# Move the whole "Added in 3.14" section down to "3.13", so every claim the
# probes still pin to 3.14 (pep758-except-syntax among them) now disagrees
# with what the table says.
sed -i.bak \
  's/^## Added in 3\.14 (unavailable on 3\.11, 3\.12, 3\.13)$/## Added in 3.13 (unavailable on 3.11, 3.12)/' \
  "$scratch_table"

mismatch_exit=0
mismatch_out=$(VERIFY_COMPAT_TABLE_PATH="$scratch_table" python3 "$probes" --check-table-only 2>&1) || mismatch_exit=$?
rm -rf "$scratch_dir"

if [ "$mismatch_exit" -ne 0 ] \
  && [[ "$mismatch_out" == *"TABLE MISMATCH: pep758-except-syntax:"* ]]; then
  pass=$((pass + 1))
else
  fail_test "moving the 3.14 heading to 3.13 makes --check-table-only fail, naming pep758-except-syntax"
  printf '%s\n' "$mismatch_out" >&2
fi

echo "verify-compat-table-crosscheck.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
