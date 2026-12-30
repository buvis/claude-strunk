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
# The 19 PEP 594 modules of the real table, in line order.
pep594_section='Removed in 3.13 / PEP 594'
expected_pep594=$'aifc\naudioop\ncgi\ncgitb\nchunk\ncrypt\nimghdr\nmailcap\nmsilib\nnis\nnntplib\nossaudiodev\npipes\nsndhdr\nspwd\nsunau\ntelnetlib\nuu\nxdrlib'

# Prints the PEP 594 labels of the listing "$1", in listing order.
pep594_labels() {
  awk -F'\t' -v s="$pep594_section" '$1 == s { print $2 }' <<<"$1"
}

# Rows from several sections. Labels are the full first cell: trailing text
# after a backticked token stays, and a label without backticks is kept.
expected_rows=(
  $'Added in 3.12 / New syntax\t`type X = int` (PEP 695)'
  $'Added in 3.12 / New syntax\tf-string comments in multiline'
  $'Added in 3.12 / Removed modules (existed in 3.11, gone in 3.12)\t`imp`'
  $'Added in 3.12 / Behavioral differences\tInvalid escape `"\\d"`'
  $'Added in 3.14 / New modules\t`annotationlib`'
)

items_exit=0
items=$(python3 "$probes" --list-items) || items_exit=$?
item_count=$(wc -l <<<"$items" | tr -d ' ')
missing_rows=0
for row in "${expected_rows[@]}"; do
  grep -Fxq "$row" <<<"$items" || missing_rows=$((missing_rows + 1))
done
if [ "$items_exit" -eq 0 ] && [ "$item_count" -eq 102 ] && [ "$missing_rows" -eq 0 ] \
  && grep -Fxq $'Removed in 3.13 / PEP 594\taifc' <<<"$items" \
  && [ "$(pep594_labels "$items")" = "$expected_pep594" ]; then
  pass=$((pass + 1))
else
  fail_test "--list-items prints 102 stable section and label identities (exit $items_exit, $item_count items, $missing_rows expected rows missing)"
  printf '%s\n' "$items" >&2
fi

# --- 7b. the listing reads the table given by --table -----------------------
# The copy of case 4 has the `imp` row deleted: one item fewer, and its
# identity is gone.
deleted_exit=0
deleted_out=$(python3 "$probes" --list-items --table "$deleted_row" 2>&1) || deleted_exit=$?
deleted_count=$(printf '%s\n' "$deleted_out" | grep -c . || true)
if [ "$deleted_exit" -eq 0 ] && [ "$deleted_count" -eq 101 ] \
  && ! grep -Fxq "${expected_rows[2]}" <<<"$deleted_out"; then
  pass=$((pass + 1))
else
  fail_test "--list-items --table lists the given table, not the default (exit $deleted_exit, $deleted_count items)"
  printf '%s\n' "$deleted_out" >&2
fi

# --- 8. every PEP 594 module line contributes items --------------------------
# A copy with the module line printed twice lists the 19 modules twice
# (83 rows + 38 = 121), so a second line cannot hide behind the first. A
# second line with other modules lists those modules. Near-miss lines that
# do not start with the exact marker add nothing.
pep594_twice="$tmp_dir/pep594-twice.md"
sed '/^PEP 594 "dead battery" modules: /p' "$real_table" >"$pep594_twice"
twice_out=$(python3 "$probes" --list-items --table "$pep594_twice" 2>/dev/null) || true
twice_count=$(printf '%s\n' "$twice_out" | grep -c . || true)
if [ "$twice_count" -eq 121 ] \
  && [ "$(pep594_labels "$twice_out")" = "$expected_pep594"$'\n'"$expected_pep594" ]; then
  pass=$((pass + 1))
else
  fail_test "a second PEP 594 module line lists its modules again (got $twice_count items)"
  printf '%s\n' "$twice_out" >&2
fi

other_line=$(printf 'PEP 594 "dead battery" modules: \x60foo\x60, \x60bar\x60.')
pep594_other="$tmp_dir/pep594-other.md"
awk -v extra="$other_line" '{ print } /^PEP 594 "dead battery" modules: / { print extra }' \
  "$real_table" >"$pep594_other"
other_exit=0
other_out=$(python3 "$probes" --list-items --table "$pep594_other" 2>&1) || other_exit=$?
other_count=$(printf '%s\n' "$other_out" | grep -c . || true)
if [ "$other_exit" -eq 0 ] && [ "$other_count" -eq 104 ] \
  && [ "$(pep594_labels "$other_out")" = "$expected_pep594"$'\nfoo\nbar' ]; then
  pass=$((pass + 1))
else
  fail_test "a second PEP 594 line with other modules lists those modules (exit $other_exit, $other_count items)"
  printf '%s\n' "$other_out" >&2
fi

near_line=$(printf 'PEP 594 note: \x60json\x60.')
near_miss="$tmp_dir/pep594-near-miss.md"
awk -v extra="$near_line" '{ print } /^PEP 594 "dead battery" modules: / { print "Not " $0; print extra }' \
  "$real_table" >"$near_miss"
near_exit=0
near_out=$(python3 "$probes" --list-items --table "$near_miss" 2>&1) || near_exit=$?
near_count=$(printf '%s\n' "$near_out" | grep -c . || true)
if [ "$near_exit" -eq 0 ] && [ "$near_count" -eq 102 ] \
  && [ "$(pep594_labels "$near_out")" = "$expected_pep594" ]; then
  pass=$((pass + 1))
else
  fail_test "a line that only contains the PEP 594 marker adds no items (exit $near_exit, $near_count items)"
  printf '%s\n' "$near_out" >&2
fi

echo "verify-compat-table-crosscheck.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
