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
# Claim "$4" (default typing-typeis, a 3.13 claim no case touches) must not
# be named: the check blames the claims that the edit affects, not all.
assert_mismatch() {
  local desc="$1" table="$2" claim="$3" unnamed="${4:-typing-typeis}" actual=0 out
  out=$(python3 "$probes" --check-table-only --table "$table" 2>&1) || actual=$?
  if [ "$actual" -ne 0 ] && [[ "$out" == *"TABLE MISMATCH: $claim:"* ]] \
    && [[ "$out" != *"TABLE MISMATCH: $unnamed:"* ]]; then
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

# --- 1b. a prose edit that names no subject still passes --------------------
# An added intro line and an added closing line change the table text but
# no row, so the check must not blame any claim.
prose_edit="$tmp_dir/prose-edit.md"
awk 'NR == 1 { print; print ""; print "An added intro line that names no subject."; next } { print }
  END { print ""; print "An added closing line that names no subject." }' \
  "$real_table" >"$prose_edit"
prose_exit=0
prose_out=$(python3 "$probes" --check-table-only --table "$prose_edit" 2>&1) || prose_exit=$?
if [ "$prose_exit" -eq 0 ] && [[ "$prose_out" != *"TABLE MISMATCH"* ]]; then
  pass=$((pass + 1))
else
  fail_test "a prose edit that names no subject passes --check-table-only (exit $prose_exit)"
  printf '%s\n' "$prose_out" >&2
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

# --- 9. every assertion names its table rows (PRD 00015) ---------------------
# Imports the probes module and checks `rows` against the --list-items output
# of case 7: a tuple on every entry, keys that exist, the two annotationlib
# rows, the four entries whose subject is in no first cell, and one row for
# each new claim whose first cell carries its subject, in a section that names
# its boundary. Every other entry has at least one row, and no row comes from
# the table at import (the copy of case 5 beside a moved heading has the same
# rows).
items_file="$tmp_dir/items.tsv"
printf '%s\n' "$items" >"$items_file"
rows_exit=0
python3 - "$probes" "$items_file" "$scratch/dev/bin/verify_compat_probes.py" \
  >"$tmp_dir/rows.out" 2>&1 <<'PYEOF' || rows_exit=$?
import importlib.util
import re
import sys

path, items_path, scratch_path = sys.argv[1:]


def load(name, file):
    spec = importlib.util.spec_from_file_location(name, file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


mod = load("verify_compat_probes", path)
# The copy of case 5 sits beside the moved-heading table. Rows are literals:
# a table edit must not change them.
scratch_mod = load("verify_compat_probes_scratch", scratch_path)
with open(items_path, encoding="utf-8") as f:
    items = {tuple(line.split("\t", 1)) for line in f.read().splitlines() if line}

pep594 = ["audioop", "cgi", "cgitb", "chunk", "imghdr", "mailcap", "nntplib",
          "pipes", "sndhdr", "sunau", "uu", "xdrlib"]
new_ids = [
    "pep695-generic-class-syntax", "fstring-backslash-syntax",
    "fstring-nesting-syntax", "fstring-multiline-comment-syntax",
    "removed-module-asyncore", "removed-module-smtpd",
    "removed-api-ssl-match-hostname", "removed-api-locale-format",
    "removed-api-pkgutil-impimporter", "deprecated-datetime-utcnow",
    "deprecated-datetime-utcfromtimestamp", "deprecated-typing-bytestring",
    "deprecated-calendar-january", "deprecated-bool-invert",
    "deprecated-gen-throw-3arg", "deprecated-tarfile-extract-no-filter",
    "tstring-syntax", "pep765-finally-syntax-warning",
    "new-module-compression-zstd", "new-module-concurrent-interpreters",
    "removed-ast-constant-n", "removed-asyncio-child-watcher",
    "removed-pkgutil-get-loader", "removed-configparser-legacyinterpolation",
    "removed-locale-resetlocale", "removed-re-template", "lazy-import-syntax",
    "comprehension-unpacking-syntax",
    "removed-http-server-cgihttprequesthandler", "removed-platform-java-ver",
] + [f"removed-pep594-{name}" for name in pep594]
annotationlib_rows = {
    ("Added in 3.14 / New modules", "`annotationlib`"),
    ("Added in 3.14 / Typing additions",
     "`annotationlib` with `Format.VALUE`, `Format.FORWARDREF`, "
     "`Format.STRING` for controlled annotation evaluation"),
}
no_row_ids = ["calendar-month-constants", "typing-extensions-typeis-backport",
              "typing-extensions-readonly-backport", "removed-lib2to3"]

errors = []
by_id = {e["id"]: e for e in mod.ASSERTIONS}
if len(mod.ASSERTIONS) != 85 or len(by_id) != 85:
    errors.append(f"{len(mod.ASSERTIONS)} assertions, {len(by_id)} ids, want 85")
if len(new_ids) != 42:
    errors.append(f"test lists {len(new_ids)} new ids, want 42")
for e in mod.ASSERTIONS:
    rows = e.get("rows")
    if not isinstance(rows, tuple):
        errors.append(f"{e['id']}: rows is {rows!r}, want a tuple")
        continue
    for row in rows:
        if row not in items:
            errors.append(f"{e['id']}: {row!r} is not a --list-items identity")
    # Only the four no-row entries may have an empty tuple.
    if not rows and e["id"] not in no_row_ids:
        errors.append(f"{e['id']}: rows is empty, want its table rows")
scratch_rows = {e["id"]: e.get("rows") for e in scratch_mod.ASSERTIONS}
for claim, e in by_id.items():
    if scratch_rows.get(claim) != e.get("rows"):
        errors.append(f"{claim}: rows change with the table: {scratch_rows.get(claim)!r}")
fstring_rows = by_id.get("fstring-multiline-comment-syntax", {}).get("rows")
if fstring_rows != (("Added in 3.12 / New syntax", "f-string comments in multiline"),):
    errors.append(f"fstring-multiline-comment-syntax: rows {fstring_rows!r}")
annotationlib = by_id.get("new-module-annotationlib", {}).get("rows")
if not isinstance(annotationlib, tuple) or len(annotationlib) != 2 \
        or set(annotationlib) != annotationlib_rows:
    errors.append(f"new-module-annotationlib: rows {annotationlib!r}")
for claim in no_row_ids:
    if by_id.get(claim, {}).get("rows") != ():
        errors.append(f"{claim}: rows {by_id.get(claim, {}).get('rows')!r}, want ()")
for claim in new_ids:
    e = by_id.get(claim)
    rows = e.get("rows") if e else None
    if not isinstance(rows, tuple) or len(rows) != 1:
        errors.append(f"{claim}: rows {rows!r}, want exactly one row")
        continue
    section, label = rows[0]
    subject = e["subject"]
    if f"`{subject}`" not in label and subject != label:
        errors.append(f"{claim}: subject {subject!r} not in first cell {label!r}")
    # The section names the version of the claim's boundary, for example
    # "Removed in 3.13 / ..." for a 3.13 removal.
    version = re.match(r"\w+ in 3\.(\d+)(?!\d)[^/]* / \S", section)
    if version is None or int(version.group(1)) != e["boundary"][1]:
        errors.append(f"{claim}: section {section!r} does not name 3.{e['boundary'][1]}")
    if claim.startswith("removed-pep594-") \
            and rows[0] != ("Removed in 3.13 / PEP 594", claim[len("removed-pep594-"):]):
        errors.append(f"{claim}: rows {rows!r}, want its PEP 594 module item")
print("\n".join(errors))
sys.exit(1 if errors else 0)
PYEOF
rows_out=$(<"$tmp_dir/rows.out")
if [ "$rows_exit" -eq 0 ] && [ -z "$rows_out" ]; then
  pass=$((pass + 1))
else
  fail_test "every assertion carries a rows tuple of listed items; 85 assertions; annotationlib, no-row and new-claim rows as designed (exit $rows_exit)"
  printf '%s\n' "$rows_out" >&2
fi

# --- 10. a plain-text subject matches its stripped first cell ----------------
# Cell padding never changes the result: the f-string comments row passes
# with no padding and with extra padding. A label that differs (a near miss
# or a longer label with the same prefix) fails, naming the claim.
plain_row='f-string comments in multiline'
for pad in '' '   '; do
  padded="$tmp_dir/padded-${#pad}.md"
  sed "s/^| $plain_row |/|$pad$plain_row$pad|/" "$real_table" >"$padded"
  padded_exit=0
  padded_out=$(python3 "$probes" --check-table-only --table "$padded" 2>&1) || padded_exit=$?
  if grep -q "^|$pad$plain_row$pad|" "$padded" && [ "$padded_exit" -eq 0 ]; then
    pass=$((pass + 1))
  else
    fail_test "the plain f-string comments row with ${#pad} spaces of cell padding passes --check-table-only (exit $padded_exit)"
    printf '%s\n' "$padded_out" >&2
  fi
done

for near in 'f-string comments in multi-line' 'f-string comments in multiline and more'; do
  near_table="$tmp_dir/near-${#near}.md"
  sed "s/^| $plain_row |/|$near|/" "$real_table" >"$near_table"
  assert_mismatch "a first cell of '$near' fails, naming fstring-multiline-comment-syntax" \
    "$near_table" "fstring-multiline-comment-syntax"
done

echo "verify-compat-table-crosscheck.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
