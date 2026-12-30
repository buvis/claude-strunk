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

# --- 7. item listing gives one stable identity per row and PEP 594 module ---
item_count=$(python3 "$probes" --list-items | wc -l | tr -d ' ')
if [ "$item_count" -eq 102 ] \
  && python3 "$probes" --list-items | grep -Fxq $'Removed in 3.13 / PEP 594\taifc' \
  && python3 "$probes" --list-items | grep -Fxq $'Added in 3.14 / New modules\t`annotationlib`'; then
  pass=$((pass + 1))
else
  fail_test "--list-items prints 102 stable section and label identities"
fi

# --- 8. every PEP 594 module line contributes items --------------------------
# A copy with the module line printed twice lists the 19 modules twice
# (83 rows + 38 = 121), so a second line cannot hide behind the first. The
# first, a middle and the last module each appear twice. A near-miss line
# that does not start with the marker adds nothing.
pep594_twice="$tmp_dir/pep594-twice.md"
sed '/^PEP 594 "dead battery" modules: /p' "$real_table" >"$pep594_twice"
twice_out=$(python3 "$probes" --list-items --table "$pep594_twice" 2>/dev/null) || true
twice_count=$(printf '%s\n' "$twice_out" | grep -c . || true)
twice_aifc=$(printf '%s\n' "$twice_out" | grep -Fxc $'Removed in 3.13 / PEP 594\taifc' || true)
twice_nis=$(printf '%s\n' "$twice_out" | grep -Fxc $'Removed in 3.13 / PEP 594\tnis' || true)
twice_xdrlib=$(printf '%s\n' "$twice_out" | grep -Fxc $'Removed in 3.13 / PEP 594\txdrlib' || true)
if [ "$twice_count" -eq 121 ] && [ "$twice_aifc" -eq 2 ] \
  && [ "$twice_nis" -eq 2 ] && [ "$twice_xdrlib" -eq 2 ]; then
  pass=$((pass + 1))
else
  fail_test "a second PEP 594 module line lists its modules again (got $twice_count items, aifc $twice_aifc, nis $twice_nis, xdrlib $twice_xdrlib)"
  printf '%s\n' "$twice_out" >&2
fi

near_miss="$tmp_dir/pep594-near-miss.md"
sed '/^PEP 594 "dead battery" modules: /{p;s/^/Not /;}' "$real_table" >"$near_miss"
near_exit=0
near_out=$(python3 "$probes" --list-items --table "$near_miss" 2>&1) || near_exit=$?
near_count=$(printf '%s\n' "$near_out" | grep -c . || true)
near_aifc=$(printf '%s\n' "$near_out" | grep -Fxc $'Removed in 3.13 / PEP 594\taifc' || true)
if [ "$near_exit" -eq 0 ] && [ "$near_count" -eq 102 ] && [ "$near_aifc" -eq 1 ]; then
  pass=$((pass + 1))
else
  fail_test "a line that only contains the PEP 594 marker adds no items (exit $near_exit, $near_count items, aifc $near_aifc)"
  printf '%s\n' "$near_out" >&2
fi

echo "verify-compat-table-crosscheck.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
