#!/usr/bin/env bash
# One-time acceptance sweep for PRD 00015 (probe compat-table rows). It
# deletes each item of the compat table once, one table line or one module
# token on the PEP 594 line, and requires the cross-check of
# dev/bin/verify_compat_probes.py to blame that item. Not run by
# dev/bin/release-checks or CI.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
probes="$repo_root/dev/bin/verify_compat_probes.py"
real_table="$repo_root/skills/check-python-compat/references/compat-table.md"
pep594_section='Removed in 3.13 / PEP 594'

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

cases=0
fail=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

# No mapfile: macOS ships /bin/bash 3.2. Capture first, so set -e stops the
# sweep when the listing fails.
listed=$(python3 "$probes" --list-items)
items=()
while IFS= read -r line; do
  items+=("$line")
done <<<"$listed"
item_count=$(python3 "$probes" --list-items | grep -c .)

for i in "${!items[@]}"; do
  cases=$((cases + 1))
  section="${items[$i]%%$'\t'*}"
  label="${items[$i]#*$'\t'}"
  copy="$tmp_dir/case-$i.md"
  export want_section="$section" want_label="$label"

  if [ "$section" = "$pep594_section" ]; then
    # Drop the token and one adjacent ", " separator from the module line.
    awk 'BEGIN { tok = "`" ENVIRON["want_label"] "`" }
      index($0, "PEP 594 \"dead battery\" modules: ") == 1 {
        if ((at = index($0, tok ", ")) > 0)
          $0 = substr($0, 1, at - 1) substr($0, at + length(tok) + 2)
        else if ((at = index($0, ", " tok)) > 0)
          $0 = substr($0, 1, at - 1) substr($0, at + length(tok) + 2)
      }
      { print }' "$real_table" >"$copy"
  else
    # The line numbers of table lines whose section and stripped first cell
    # equal the item. The section is the "## " heading up to " (" and the
    # "### " heading, joined by " / ".
    nos=$(awk '
      BEGIN { want = ENVIRON["want_section"]; label = ENVIRON["want_label"] }
      /^## / { h2 = substr($0, 4); sub(/ \(.*$/, "", h2); h3 = ""; next }
      /^### / { h3 = substr($0, 5); next }
      /^\|/ {
        cell = substr($0, 2)
        at = index(cell, "|")
        if (at > 0) cell = substr(cell, 1, at - 1)
        gsub(/^[ \t]+|[ \t]+$/, "", cell)
        if (h2 " / " h3 == want && cell == label) print NR
      }' "$real_table")
    line_nos=()
    while IFS= read -r n; do
      [ -z "$n" ] || line_nos+=("$n")
    done <<<"$nos"
    if [ "${#line_nos[@]}" -ne 1 ]; then
      fail_test "row[$section|$label]: want one table line, found ${#line_nos[@]}"
      continue
    fi
    awk -v n="${line_nos[0]}" 'NR != n' "$real_table" >"$copy"
  fi

  # The copy lists the original items with exactly this one removed.
  want_list=$(for j in "${!items[@]}"; do
    [ "$j" -eq "$i" ] || printf '%s\n' "${items[$j]}"
  done)
  list_exit=0
  got_list=$(python3 "$probes" --list-items --table "$copy" 2>&1) || list_exit=$?
  if [ "$list_exit" -ne 0 ] || [ "$got_list" != "$want_list" ]; then
    fail_test "row[$section|$label]: the copy does not delete exactly this item (exit $list_exit)"
    diff <(printf '%s\n' "$want_list") <(printf '%s\n' "$got_list") >&2 || true
    continue
  fi

  check_exit=0
  out=$(python3 "$probes" --check-table-only --table "$copy" 2>&1) || check_exit=$?
  if [ "$check_exit" -ne 1 ] \
    || ! grep -Fq -- "TABLE MISMATCH: row[$section|$label]:" <<<"$out"; then
    fail_test "row[$section|$label]: deletion not caught (exit $check_exit)"
    printf '%s\n' "$out" >&2
  fi
done

if [ "$cases" -ne "$item_count" ]; then
  fail_test "ran $cases cases, --list-items prints $item_count items"
fi

echo "sweep-compat-table.test.sh: $cases deletions, $fail missed"
[ "$fail" -eq 0 ]
