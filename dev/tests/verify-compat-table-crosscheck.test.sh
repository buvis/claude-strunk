#!/usr/bin/env bash
# Regression tests for the compat-table cross-check in
# dev/bin/verify_compat_probes.py (PRD 00007-add-compat-verify-script-v1,
# rework cycle 1, task 6 finding BOB: "the release gate never reads
# compat-table.md"). Most cases use `--check-table-only`, which skips the
# interpreter probe matrix; the last case runs the real driver.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
probes="$repo_root/dev/bin/verify_compat_probes.py"
real_table="$repo_root/skills/check-python-compat/references/compat-table.md"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

pass=0
fail=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

# Cross-checks the table "$2" and expects a mismatch that names claim "$3".
assert_mismatch() {
  local desc="$1" table="$2" claim="$3" actual=0 out
  out=$(python3 "$probes" --check-table-only --table "$table" 2>&1) || actual=$?
  if [ "$actual" -ne 0 ] && [[ "$out" == *"TABLE MISMATCH: $claim:"* ]]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (got exit $actual)"
    printf '%s\n' "$out" >&2
  fi
}

# --- 1. the real, unmodified compat table is consistent with the probes ----
clean_exit=0
clean_out=$(python3 "$probes" --check-table-only 2>&1) || clean_exit=$?
if [ "$clean_exit" -eq 0 ]; then
  pass=$((pass + 1))
else
  fail_test "the real compat-table.md is consistent with ASSERTIONS (clean exit expected)"
  printf '%s\n' "$clean_out" >&2
fi

# --- 2. a table-only edit (moving a boundary heading) is caught ------------
# Move the whole "Added in 3.14" section down to "3.13", so every claim the
# probes still pin to 3.14 (pep758-except-syntax among them) now disagrees
# with what the table says.
moved_heading="$tmp_dir/moved-heading.md"
sed 's/^## Added in 3\.14 (unavailable on 3\.11, 3\.12, 3\.13)$/## Added in 3.13 (unavailable on 3.11, 3.12)/' \
  "$real_table" >"$moved_heading"
assert_mismatch "moving the 3.14 heading to 3.13 fails, naming pep758-except-syntax" \
  "$moved_heading" "pep758-except-syntax"

# --- 3. a subject named under a second version is caught --------------------
# The row stays under 3.15, and a note under another version names the same
# subject. Every section that holds the subject must carry the probe's
# boundary, so a moved row cannot hide behind a note left at the old place.
second_version="$tmp_dir/second-version.md"
cp "$real_table" "$second_version"
printf '\n## Added in 3.13 (note)\n\nSee also \x60profiling\x60.\n' >>"$second_version"
assert_mismatch "a subject that also appears under another version fails" \
  "$second_version" "new-module-profiling"

# --- 4. a deleted row is caught, not matched by a longer name ---------------
# With the `imp` row gone, "imp" still occurs inside `importlib` and
# `pkgutil.ImpImporter`. Only the exact backticked subject counts.
deleted_row="$tmp_dir/deleted-row.md"
grep -vF "| \`imp\` | \`importlib\` |" "$real_table" >"$deleted_row"
assert_mismatch "a deleted row fails even when a longer name contains the subject" \
  "$deleted_row" "removed-module-imp"

# --- 5. the release-gate driver names the claim, once -----------------------
# A scratch repo holds the real driver and probes and the table of case 2.
scratch="$tmp_dir/scratch-repo"
mkdir -p "$scratch/dev/bin" "$scratch/skills/check-python-compat/references"
cp "$repo_root/dev/bin/verify-compat" "$probes" "$scratch/dev/bin/"
cp "$moved_heading" "$scratch/skills/check-python-compat/references/compat-table.md"

driver_exit=0
driver_out=$("$scratch/dev/bin/verify-compat" 2>&1) || driver_exit=$?
named=$(printf '%s\n' "$driver_out" | grep -c '^TABLE MISMATCH: pep758-except-syntax:' || true)
if [ "$driver_exit" -ne 0 ] && [ "$named" -eq 1 ]; then
  pass=$((pass + 1))
else
  fail_test "verify-compat exits non-zero on a table mismatch and prints the claim once (exit $driver_exit, printed $named times)"
  printf '%s\n' "$driver_out" >&2
fi

# --- 6. an unknown flag is an error ------------------------------------------
# A misspelled `--table` must not be dropped: the run would check the real
# table and pass for the wrong reason.
typo_exit=0
python3 "$probes" --check-table-only --tabel "$moved_heading" >/dev/null 2>&1 || typo_exit=$?
if [ "$typo_exit" -eq 2 ]; then
  pass=$((pass + 1))
else
  fail_test "an unknown flag exits 2 (got exit $typo_exit)"
fi

echo "verify-compat-table-crosscheck.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
