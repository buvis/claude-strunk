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

# Copies the two sibling modules of the probes file into directory "$1".
copy_siblings() {
  cp "$repo_root/dev/bin/compat_table.py" "$repo_root/dev/bin/compat_probe_helpers.py" "$1/"
}

# Cross-checks the table "$2" and expects a mismatch that names claim "$3".
# Claim "$4" (default typing-typeis, a 3.13 claim no case touches) must not
# be named: the check blames the claims that the edit affects, not all.
# "$5" is the probes file to run (default "$probes").
assert_mismatch() {
  local desc="$1" table="$2" claim="$3" unnamed="${4:-typing-typeis}" actual=0 out
  local probes_path="${5:-$probes}"
  out=$(python3 "$probes_path" --check-table-only --table "$table" 2>&1) || actual=$?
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
copy_siblings "$scratch/dev/bin" \
  || fail_test "the scratch repo dev/bin gets compat_table.py and compat_probe_helpers.py beside the probes copy"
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
awk -v extra="$near_line" '{ print } /^PEP 594 "dead battery" modules: / { print ""; print "Not " $0; print extra }' \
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
# Every row of every entry, old claims too: its first cell carries the
# entry's subject, and its section names the version of the entry's
# boundary, for example "Removed in 3.13 / ..." for a 3.13 removal. A row of
# another feature cannot stand in for the entry's own row.
for e in mod.ASSERTIONS:
    rows = e.get("rows")
    subject = e["subject"]
    for section, label in rows if isinstance(rows, tuple) else ():
        if f"`{subject}`" not in label and subject != label:
            errors.append(f"{e['id']}: subject {subject!r} not in first cell {label!r}")
        version = re.match(r"\w+ in 3\.(\d+)(?!\d)[^/]* / \S", section)
        if version is None or int(version.group(1)) != e["boundary"][1]:
            errors.append(f"{e['id']}: section {section!r} does not name 3.{e['boundary'][1]}")
for claim in new_ids:
    e = by_id.get(claim)
    rows = e.get("rows") if e else None
    if not isinstance(rows, tuple) or len(rows) != 1:
        errors.append(f"{claim}: rows {rows!r}, want exactly one row")
        continue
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

# --- 11. row coverage: every table item has a probe or an exemption ---------
# PRD 00015. The real table prints no TABLE MISMATCH at all (case 1 already
# checks its exit 0).
if [[ "$clean_out" != *"TABLE MISMATCH"* ]]; then
  pass=$((pass + 1))
else
  fail_test "the real compat-table.md prints no TABLE MISMATCH line"
  printf '%s\n' "$clean_out" >&2
fi

s312_syntax='Added in 3.12 / New syntax'
s312_mods='Added in 3.12 / Removed modules (existed in 3.11, gone in 3.12)'
s312_apis='Added in 3.12 / Removed APIs (individual symbols, not whole modules)'
s312_dep='Added in 3.12 / Deprecated in 3.12 (still works but warns)'
s314_mods='Added in 3.14 / New modules'
s314_typing='Added in 3.14 / Typing additions'
s315_mods='Added in 3.15 / New modules'
s315_apis='Added in 3.15 / Removed APIs'
typing_annotationlib="\`annotationlib\` with \`Format.VALUE\`, \`Format.FORWARDREF\`, \`Format.STRING\` for controlled annotation evaluation"

# Cross-checks the table "$2" with the probes file "$3". Expects exit 1,
# each line "TABLE MISMATCH: $5"... exactly once, and "$4" lines that start
# with "TABLE MISMATCH: row[" in all, so no other item is blamed. The output
# stays in last_out for extra checks.
last_out=''
assert_row_lines() {
  local desc="$1" table="$2" probes_path="$3" want="$4" actual=0 line missing=0 got
  shift 4
  last_out=$(python3 "$probes_path" --check-table-only --table "$table" 2>&1) || actual=$?
  for line in "$@"; do
    [ "$(grep -Fxc -- "TABLE MISMATCH: $line" <<<"$last_out" || true)" -eq 1 ] \
      || missing=$((missing + 1))
  done
  got=$(grep -c '^TABLE MISMATCH: row\[' <<<"$last_out" || true)
  if [ "$actual" -eq 1 ] && [ "$missing" -eq 0 ] && [ "$got" -eq "$want" ]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (exit $actual, $missing expected lines missing, $got row lines, want $want)"
    printf '%s\n' "$last_out" >&2
  fi
}

# Cross-checks the table "$2" with the probes file "$3" and expects exit 0
# and no TABLE MISMATCH line.
assert_table_clean() {
  local desc="$1" table="$2" probes_path="$3" actual=0 out
  out=$(python3 "$probes_path" --check-table-only --table "$table" 2>&1) || actual=$?
  if [ "$actual" -eq 0 ] && [[ "$out" != *"TABLE MISMATCH"* ]]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (exit $actual)"
    printf '%s\n' "$out" >&2
  fi
}

# --- 11a. a deleted row whose name is a prefix of a longer name ---------------
# `locale.format` still occurs inside `locale.format_string`.
no_locale_format="$tmp_dir/no-locale-format.md"
grep -vF "| \`locale.format\` | \`locale.format_string\` |" "$real_table" >"$no_locale_format"
assert_row_lines "a deleted locale.format row fails, though locale.format_string remains" \
  "$no_locale_format" "$probes" 1 \
  "row[$s312_apis|\`locale.format\`]: probe removed-api-locale-format names no table item"

# --- 11b. either annotationlib row deleted alone ------------------------------
no_annotationlib_module="$tmp_dir/no-annotationlib-module.md"
grep -vF "| \`annotationlib\` | Introspect" "$real_table" >"$no_annotationlib_module"
assert_row_lines "the New modules annotationlib row deleted alone fails, naming that row" \
  "$no_annotationlib_module" "$probes" 1 \
  "row[$s314_mods|\`annotationlib\`]: probe new-module-annotationlib names no table item"

no_annotationlib_typing="$tmp_dir/no-annotationlib-typing.md"
grep -vF "| $typing_annotationlib |" "$real_table" >"$no_annotationlib_typing"
assert_row_lines "the Typing additions annotationlib row deleted alone fails, naming that row" \
  "$no_annotationlib_typing" "$probes" 1 \
  "row[$s314_typing|$typing_annotationlib]: probe new-module-annotationlib names no table item"

# --- 11c. an added row with no probe and no exemption -------------------------
# Seven added rows in six sections of every version, Behavioral changes and a
# "Removed in" section among them: names that extend a probed name, and a
# plain label that extends the plain f-string comments label. None is probed.
s313_typing='Added in 3.13 / Typing additions'
s314_behavior='Added in 3.14 / Behavioral changes'
s313_removals='Removed in 3.13 / Additional removals in 3.13'
added_rows="$tmp_dir/added-rows.md"
awk '{ print }
  index($0, "| `platform.java_ver` |") == 1 { print "| `platform.java_ver2` | no replacement |"; print "| `platform.java_ver0` | no replacement |" }
  index($0, "| `profiling` |") == 1 { print "| `profilingx` | not a module | none |" }
  index($0, "| f-string comments in multiline |") == 1 { print "| f-string comments in multiline, again | not allowed |" }
  index($0, "| `copy.replace()` |") == 1 { print "| `copy.replacex()` | none |" }
  index($0, "| `repr(Union[int, str])` |") == 1 { print "| `repr(Union[int, bytes])` | a | b | c |" }
  index($0, "| `typing.io` |") == 1 { print "| `typing.iox` | none |" }' \
  "$real_table" >"$added_rows"
# Sorted by (section, label): not table order ("Removed in 3.13" comes
# before 3.15 there, and java_ver2 before java_ver0), not section length.
added_lines=(
  "row[$s312_syntax|f-string comments in multiline, again]: item has no probe or exemption"
  "row[$s313_typing|\`copy.replacex()\`]: item has no probe or exemption"
  "row[$s314_behavior|\`repr(Union[int, bytes])\`]: item has no probe or exemption"
  "row[$s315_mods|\`profilingx\`]: item has no probe or exemption"
  "row[$s315_apis|\`platform.java_ver0\`]: item has no probe or exemption"
  "row[$s315_apis|\`platform.java_ver2\`]: item has no probe or exemption"
  "row[$s313_removals|\`typing.iox\`]: item has no probe or exemption"
)
assert_row_lines "added rows with no probe and no exemption fail in every section, each named" \
  "$added_rows" "$probes" 7 "${added_lines[@]}"
got_order=$(grep '^TABLE MISMATCH: row\[' <<<"$last_out" || true)
if [ "$got_order" = "$(printf 'TABLE MISMATCH: %s\n' "${added_lines[@]}")" ]; then
  pass=$((pass + 1))
else
  fail_test "row lines are sorted by (section, label) across six sections"
  printf '%s\n' "$last_out" >&2
fi

# --- 11d. a module deleted from the PEP 594 line ------------------------------
# `audioop` is probed; `msilib` is exempt, so its exemption names no item.
no_pep594_modules="$tmp_dir/no-pep594-modules.md"
sed "/^PEP 594 \"dead battery\" modules: /s/\`audioop\`, //; /^PEP 594 \"dead battery\" modules: /s/\`msilib\`, //" \
  "$real_table" >"$no_pep594_modules"
assert_row_lines "modules deleted from the PEP 594 line fail, each named" \
  "$no_pep594_modules" "$probes" 2 \
  "row[$pep594_section|audioop]: probe removed-pep594-audioop names no table item" \
  "row[$pep594_section|msilib]: exemption is stale; names no table item"

# --- 11e. a row moved to another ### section of the same ## -------------------
# The 3.12 boundary still holds, so only row coverage sees the move. Lines
# sort by section: Removed APIs before Removed modules.
moved_row="$tmp_dir/moved-row.md"
awk '$0 == "| `asyncore` | `asyncio` |" { next } { print }
  index($0, "| `pathlib.Path.link_to` |") == 1 { print "| `asyncore` | `asyncio` |" }' \
  "$real_table" >"$moved_row"
moved_api="row[$s312_apis|\`asyncore\`]: item has no probe or exemption"
moved_mods="row[$s312_mods|\`asyncore\`]: probe removed-module-asyncore names no table item"
assert_row_lines "asyncore moved from Removed modules to Removed APIs fails, naming both keys" \
  "$moved_row" "$probes" 2 "$moved_api" "$moved_mods"
if [[ "$last_out" == *"TABLE MISMATCH: $moved_api"*"TABLE MISMATCH: $moved_mods"* ]]; then
  pass=$((pass + 1))
else
  fail_test "row lines are sorted by section: the Removed APIs line comes first"
  printf '%s\n' "$last_out" >&2
fi

# --- 11f. a duplicate item fails once per repeated key ------------------------
dup_annotationlib="$tmp_dir/dup-annotationlib.md"
sed "/^| \`annotationlib\` | Introspect/p" "$real_table" >"$dup_annotationlib"
assert_row_lines "a copied New modules annotationlib row fails with duplicate item, once" \
  "$dup_annotationlib" "$probes" 1 "row[$s314_mods|\`annotationlib\`]: duplicate item"

# Three copies of the row are still one repeated key: one line.
trip_annotationlib="$tmp_dir/trip-annotationlib.md"
sed "/^| \`annotationlib\` | Introspect/{p;p;}" "$real_table" >"$trip_annotationlib"
assert_row_lines "three copies of the New modules annotationlib row fail with duplicate item, once" \
  "$trip_annotationlib" "$probes" 1 "row[$s314_mods|\`annotationlib\`]: duplicate item"

# The copy of case 8 prints the module line twice: 19 repeated keys.
assert_row_lines "a second PEP 594 module line fails with duplicate item for each module" \
  "$pep594_twice" "$probes" 19 \
  "row[$pep594_section|aifc]: duplicate item" "row[$pep594_section|xdrlib]: duplicate item"

# --- 12. exemptions injected into a probes copy -------------------------------
# Copies the probes file to "$1" and adds each Python line "$2"... before the
# main block, so EXEMPT_ITEMS holds the test exemptions. Returns non-zero when
# the copy fails or the main-block line is not there exactly once.
inject_exemptions() {
  local dest="$1"
  shift
  cp "$probes" "$dest" || return 1
  copy_siblings "$(dirname "$dest")" || return 1
  python3 - "$dest" "$@" <<'PYEOF'
import sys

path, *lines = sys.argv[1:]
with open(path, encoding="utf-8") as f:
    text = f.read().splitlines(keepends=True)
marker = 'if __name__ == "__main__":\n'
if text.count(marker) != 1:
    sys.exit(f"{path}: want one main-block line, found {text.count(marker)}")
at = text.index(marker)
text[at:at] = [line + "\n" for line in lines]
with open(path, "w", encoding="utf-8") as f:
    f.writelines(text)
PYEOF
}

# Prints a Python line that sets the exemption of section "$1", label "$2"
# to the Python expression "$3".
exemption() {
  printf 'EXEMPT_ITEMS[("%s", "%s")] = %s' "$1" "$2" "$3"
}

# --- 12a. an exemption of a probed item is stale ------------------------------
stale_probes="$tmp_dir/stale-probes.py"
if inject_exemptions "$stale_probes" \
  "$(exemption "$s312_mods" "\`imp\`" '"a test reason, checked 2026-12-30"')" \
  "$(exemption "$pep594_section" 'cgi' '"a test reason, checked 2026-12-30"')"; then
  assert_row_lines "exemptions of the probed imp and cgi items fail as stale" \
    "$real_table" "$stale_probes" 2 \
    "row[$s312_mods|\`imp\`]: exemption is stale; item is probed" \
    "row[$pep594_section|cgi]: exemption is stale; item is probed"
  assert_mismatch "a stale imp exemption names its row, not the removed-module-imp claim" \
    "$real_table" "row[$s312_mods|\`imp\`]" "removed-module-imp" "$stale_probes"
else
  fail_test "inject the stale imp and cgi exemptions into a probes copy"
fi

# --- 12b. an exemption of an unprobed item is not stale -----------------------
# The near miss of 12a: the row of 11c with no probe, now exempt, passes. On
# the real table, where the row is absent, the same exemption names no item.
one_added_row="$tmp_dir/one-added-row.md"
awk '{ print }
  index($0, "| `platform.java_ver` |") == 1 { print "| `platform.java_ver2` | no replacement |" }' \
  "$real_table" >"$one_added_row"
unprobed_probes="$tmp_dir/unprobed-probes.py"
if inject_exemptions "$unprobed_probes" \
  "$(exemption "$s315_apis" "\`platform.java_ver2\`" '"a test reason, checked 2026-12-30"')"; then
  assert_table_clean "an exemption of an added unprobed row passes, not stale" \
    "$one_added_row" "$unprobed_probes"
  assert_row_lines "an exemption of a row the table lacks fails as stale" \
    "$real_table" "$unprobed_probes" 1 \
    "row[$s315_apis|\`platform.java_ver2\`]: exemption is stale; names no table item"
else
  fail_test "inject the platform.java_ver2 exemption into a probes copy"
fi

# --- 12c. an exemption reason is one nonblank line ----------------------------
# Each override keeps an exempt key, so only the reason shape can fail. A
# valid one-line override of an exempt key passes.
blank_probes="$tmp_dir/blank-probes.py"
if inject_exemptions "$blank_probes" \
  "$(exemption "$s312_dep" "\`typing.Hashable\`" '"   "')" \
  "$(exemption "$s312_dep" "\`typing.Sized\`" '""')" \
  "$(exemption "$s312_dep" "\`shutil.rmtree(onerror=...)\`" 'None')"; then
  assert_row_lines "a blank, empty or non-str exemption reason fails" \
    "$real_table" "$blank_probes" 3 \
    "row[$s312_dep|\`typing.Hashable\`]: exemption reason must be one nonblank line" \
    "row[$s312_dep|\`typing.Sized\`]: exemption reason must be one nonblank line" \
    "row[$s312_dep|\`shutil.rmtree(onerror=...)\`]: exemption reason must be one nonblank line"
else
  fail_test "inject the blank exemption reasons into a probes copy"
fi

multiline_probes="$tmp_dir/multiline-probes.py"
if inject_exemptions "$multiline_probes" \
  "$(exemption "$pep594_section" 'nis' '"checked 2026-12-30\nsecond line"')" \
  "$(exemption "$pep594_section" 'spwd' '"checked 2026-12-30\rsecond line"')" \
  "$(exemption "$pep594_section" 'ossaudiodev' '"one line, checked 2026-12-30\n"')"; then
  assert_row_lines "a two-line exemption reason fails, with a newline or a carriage return" \
    "$real_table" "$multiline_probes" 3 \
    "row[$pep594_section|nis]: exemption reason must be one nonblank line" \
    "row[$pep594_section|spwd]: exemption reason must be one nonblank line" \
    "row[$pep594_section|ossaudiodev]: exemption reason must be one nonblank line"
else
  fail_test "inject the two-line exemption reasons into a probes copy"
fi

# The shape counts, not the words: a padded one-line reason passes, and so
# does one with no date and no "checked".
oneline_probes="$tmp_dir/oneline-probes.py"
if inject_exemptions "$oneline_probes" \
  "$(exemption "$s312_dep" "\`typing.Hashable\`" '"  a test reason, checked 2026-12-30  "')" \
  "$(exemption "$s312_dep" "\`typing.Sized\`" '"a test reason with no date"')"; then
  assert_table_clean "a one-line exemption reason passes, with or without a date" \
    "$real_table" "$oneline_probes"
else
  fail_test "inject the one-line exemption reason into a probes copy"
fi

# --- 13. the checks called directly, with the exemptions they are given ------
# Imports the probes module. validate_row_coverage uses its exempt argument,
# not EXEMPT_ITEMS; validate_exemptions checks the keys and reasons it is
# given. Both return bare lines (no TABLE MISMATCH prefix), sorted by
# (section, label) then reason. No exempt key carries a probe's subject.
direct_exit=0
python3 - "$probes" "$real_table" >"$tmp_dir/direct.out" 2>&1 <<'PYEOF' || direct_exit=$?
import importlib.util
import sys
from pathlib import Path

path, table = sys.argv[1], Path(sys.argv[2])
spec = importlib.util.spec_from_file_location("verify_compat_probes", path)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
items = mod.parse_table_items(table.read_text())
exempt = dict(mod.EXEMPT_ITEMS)
imp = ("Added in 3.12 / Removed modules (existed in 3.11, gone in 3.12)", "`imp`")
absent = ("Added in 3.15 / Removed APIs", "`platform.java_ver2`")
stale = "exemption is stale; item is probed"
uncovered = "item has no probe or exemption"
gone = "exemption is stale; names no table item"
shape = "exemption reason must be one nonblank line"


def lines(*found):
    return [f"row[{s}|{l}]: {r}" for s, l, r in sorted(found)]


errors = []


def expect(desc, got, want):
    if got != want:
        errors.append(f"{desc}: got {got!r}, want {want!r}")


if len(exempt) != 20:
    errors.append(f"EXEMPT_ITEMS has {len(exempt)} keys, want 20")
for s, l in exempt:
    for e in mod.ASSERTIONS:
        if e.get("rows") and (f"`{e['subject']}`" in l or e["subject"] == l):
            errors.append(f"exempt key {(s, l)!r} carries the subject of {e['id']}")
cover = mod.validate_row_coverage
expect("coverage with EXEMPT_ITEMS", cover(mod.ASSERTIONS, exempt, table), [])
expect("coverage with a stale imp exemption added",
       cover(mod.ASSERTIONS, {**exempt, imp: "r"}, table), lines((*imp, stale)))
expect("coverage with only the imp exemption",
       cover(mod.ASSERTIONS, {imp: "r"}, table),
       lines((*imp, stale), *((s, l, uncovered) for s, l in exempt)))
check = mod.validate_exemptions
expect("exemptions EXEMPT_ITEMS", check(exempt, items), [])
expect("a blank reason", check({imp: ""}, items), lines((*imp, shape)))
expect("a key the table lacks", check({absent: "a reason"}, items), lines((*absent, gone)))
expect("a two-line reason and a non-str reason of a missing key",
       check({absent: 5, imp: "checked\nsecond line"}, items),
       lines((*imp, shape), (*absent, gone), (*absent, shape)))
print("\n".join(errors))
sys.exit(1 if errors else 0)
PYEOF
direct_out=$(<"$tmp_dir/direct.out")
if [ "$direct_exit" -eq 0 ] && [ -z "$direct_out" ]; then
  pass=$((pass + 1))
else
  fail_test "validate_row_coverage and validate_exemptions check the exemptions they are given (exit $direct_exit)"
  printf '%s\n' "$direct_out" >&2
fi

# --- 14. a plain run (no --check-table-only) also checks row coverage --------
# The probe matrix runs on uv-managed CPython 3.12; the table copy of 11c
# must still fail the run with its row lines.
plain_exit=0
plain_out=$(UV_PYTHON_PREFERENCE=only-managed uv run --python 3.12 --no-project \
  --with typing_extensions==4.16.0 "$probes" --table "$added_rows" 2>&1) || plain_exit=$?
plain_line="TABLE MISMATCH: ${added_lines[5]}"
if [ "$plain_exit" -eq 1 ] && [ "$(grep -Fxc -- "$plain_line" <<<"$plain_out" || true)" -eq 1 ]; then
  pass=$((pass + 1))
else
  fail_test "a plain probe run on a table with an unprobed row exits 1 and names the row (exit $plain_exit)"
  printf '%s\n' "$plain_out" >&2
fi

# --- 15. the PEP 594 paragraph runs to the next blank line --------------------
# Writes the real table to "$1" with the marker line wrapped: a line break
# follows each module of the comma list "$2", and the text "$3" starts the
# continuation line after the first break. No blank line is added.
wrap_pep594() {
  awk -v brk="$2" -v ins="$3" 'BEGIN { n = split(brk, b, ",") }
    index($0, "PEP 594 \"dead battery\" modules: ") == 1 {
      for (i = 1; i <= n; i++)
        gsub("`" b[i] "`, ", "`" b[i] "`,\n" (i == 1 ? ins : ""))
    }
    { print }' "$real_table" >"$1"
}

wrapped2="$tmp_dir/wrapped2.md"
wrap_pep594 "$wrapped2" audioop ''
wrapped_list=$(python3 "$probes" --list-items --table "$wrapped2" 2>&1) || true
wrapped_exit=0
wrapped_check=$(python3 "$probes" --check-table-only --table "$wrapped2" 2>&1) || wrapped_exit=$?
if [ "$wrapped_list" = "$items" ] && [ "$wrapped_exit" -eq 0 ] && [ -z "$wrapped_check" ]; then
  pass=$((pass + 1))
else
  fail_test "reflowing the PEP 594 paragraph after audioop keeps the listing and passes (exit $wrapped_exit)"
  printf '%s\n%s\n' "$wrapped_check" "$wrapped_list" >&2
fi

wrapped3="$tmp_dir/wrapped3.md"
wrap_pep594 "$wrapped3" audioop,nis ''
wrapped3_out=$(python3 "$probes" --list-items --table "$wrapped3" 2>&1) || true
if [ "$(grep -c '^`' "$wrapped3")" -eq 2 ] && [ "$(pep594_labels "$wrapped3_out")" = "$expected_pep594" ]; then
  pass=$((pass + 1))
else
  fail_test "a PEP 594 paragraph wrapped over three lines lists the 19 modules in source order"
  printf '%s\n' "$wrapped3_out" >&2
fi

newmod_line="TABLE MISMATCH: row[$pep594_section|newmod]: item has no probe or exemption"
newmod_wrapped="$tmp_dir/newmod-wrapped.md"
wrap_pep594 "$newmod_wrapped" audioop "\`newmod\`, "
newmod_exit=0
newmod_out=$(python3 "$probes" --check-table-only --table "$newmod_wrapped" 2>&1) || newmod_exit=$?
if [ "$newmod_exit" -eq 1 ] && [ "$newmod_out" = "$newmod_line" ]; then
  pass=$((pass + 1))
else
  fail_test "a module added on a continuation line fails with exactly one mismatch line (exit $newmod_exit)"
  printf '%s\n' "$newmod_out" >&2
fi

newmod_apart="$tmp_dir/newmod-apart.md"
awk '{ print } /^PEP 594 "dead battery" modules: / { print ""; print "`newmod`, again." }' \
  "$real_table" >"$newmod_apart"
apart_exit=0
apart_out=$(python3 "$probes" --check-table-only --table "$newmod_apart" 2>&1) || apart_exit=$?
if [ "$apart_exit" -eq 0 ] && [ -z "$apart_out" ] && grep -Fq "\`newmod\`, again." "$newmod_apart"; then
  pass=$((pass + 1))
else
  fail_test "a token after a blank line is not part of the PEP 594 paragraph (exit $apart_exit)"
  printf '%s\n' "$apart_out" >&2
fi

heading_end="$tmp_dir/heading-end.md"
awk -v t='`' '/^## / { h2 = $0 } { print }
  /^PEP 594 "dead battery" modules: / { print "## Notes on " t "headtok" t; print h2 }' \
  "$real_table" >"$heading_end"
heading_out=$(python3 "$probes" --list-items --table "$heading_end" 2>&1) || true
if grep -Fq "## Notes on \`headtok\`" "$heading_end" && [ "$heading_out" = "$items" ]; then
  pass=$((pass + 1))
else
  fail_test "a paragraph ends at a heading line, and a token on it is not an item"
  printf '%s\n' "$heading_out" >&2
fi

echo "verify-compat-table-crosscheck.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
