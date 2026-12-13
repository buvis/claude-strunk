#!/usr/bin/env bash
# Regression tests for dev/bin/lint-skills (the R1-R5 review findings),
# dev/bin/release-checks exit status, and the plugin/marketplace manifest
# version comparison from .github/workflows/lint.yml. These previously
# existed only as one-off fixture runs during review (see PRD
# 00003-add-release-skill-lint-v1, review finding R13).
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
lint_skills="$repo_root/dev/bin/lint-skills"
release_checks="$repo_root/dev/bin/release-checks"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

pass=0
fail=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

assert_exit() {
  local desc="$1" expected="$2"
  shift 2
  local actual=0 out
  out=$("$@" 2>&1) || actual=$?
  if [ "$actual" -eq "$expected" ]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (expected exit $expected, got $actual)"
    printf '%s\n' "$out" >&2
  fi
}

assert_output_contains() {
  local desc="$1" needle="$2"
  shift 2
  local out
  out=$("$@" 2>&1) || true
  if [[ "$out" == *"$needle"* ]]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (expected output to contain: $needle)"
    printf '%s\n' "$out" >&2
  fi
}

assert_output_not_contains() {
  local desc="$1" needle="$2"
  shift 2
  local out
  out=$("$@" 2>&1) || true
  if [[ "$out" != *"$needle"* ]]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (expected output NOT to contain: $needle)"
    printf '%s\n' "$out" >&2
  fi
}

make_skill() {
  local dir="$1" name="$2" body="${3:-}" skill_file="${4:-SKILL.md}"
  mkdir -p "$dir"
  {
    printf -- '---\n'
    printf 'name: %s\n' "$name"
    printf 'description: Use when testing.\n'
    printf -- '---\n'
    printf '%s\n' "$body"
  } >"$dir/$skill_file"
}

# --- R1: fail loud on a missing or empty skills root -----------------------
assert_exit "missing skills root fails loud" 1 "$lint_skills" "$tmp_dir/does-not-exist"

empty_root="$tmp_dir/empty-root"
mkdir -p "$empty_root"
assert_exit "empty skills root fails loud" 1 "$lint_skills" "$empty_root"

# --- R2: a bare-digit heading run must not wipe prefixed sibling groups ----
r2_root="$tmp_dir/r2"
make_skill "$r2_root/good" "good" "## Mode 1
### 1. Step one
### 2. Step two
## Mode 2"
assert_exit "bare-digit run leaves prefixed sibling groups intact" 0 "$lint_skills" "$r2_root"

r2_bad_root="$tmp_dir/r2-bad"
make_skill "$r2_bad_root/bad" "bad" "## Mode 1
### 1. Step one
#### Mode 2"
assert_exit "a real skipped heading level is still caught" 1 "$lint_skills" "$r2_bad_root"

# --- R3: checks read the actual on-disk SKILL.md path, not a hard-coded one
r3_root="$tmp_dir/r3"
make_skill "$r3_root/lower" "mismatched-name" "" "skill.md"
assert_output_contains "a lowercase skill.md is read for the name check" \
  "lower/skill.md: name:" "$lint_skills" "$r3_root"

# --- R4: backtick-form reference cleanup must not mangle parens/#/? --------
r4_root="$tmp_dir/r4/skill"
mkdir -p "$r4_root/scripts"
: >"$r4_root/scripts/a#b.sh"
make_skill "$r4_root" "skill" 'See `scripts/a#b.sh` for details.'
assert_output_not_contains "a literal # in a backtick path is not treated as a URL fragment" \
  "does not resolve" "$lint_skills" "$tmp_dir/r4"

# --- R5: check_headings stays at or under the 50-line function limit -------
heading_lines=$(awk '
  /^check_headings\(\)/ { start = NR }
  start && /^}/ { print NR - start + 1; exit }
' "$lint_skills")
if [ "${heading_lines:-9999}" -le 50 ]; then
  pass=$((pass + 1))
else
  fail_test "check_headings is $heading_lines lines, exceeds the 50-line limit"
fi

# --- the repo's own skills/ still lints clean ------------------------------
assert_exit "the repo's real skills/ directory lints clean" 0 "$lint_skills" "$repo_root/skills"

# --- release-checks exit status --------------------------------------------
scratch="$tmp_dir/scratch-repo"
mkdir -p "$scratch/dev/bin" "$scratch/skills"
cp "$lint_skills" "$scratch/dev/bin/lint-skills"
cp "$release_checks" "$scratch/dev/bin/release-checks"
cp "$repo_root/dev/bin/verify-compat" "$scratch/dev/bin/verify-compat"
cp "$repo_root/dev/bin/verify_compat_probes.py" "$scratch/dev/bin/verify_compat_probes.py"
chmod +x "$scratch/dev/bin/lint-skills" "$scratch/dev/bin/release-checks" "$scratch/dev/bin/verify-compat"
# verify_compat_probes.py cross-checks against the real compat-table.md by
# default; point it at the real one via the env override rather than
# copying it under $scratch/skills/, which would need its own SKILL.md to
# satisfy release-checks' "every skill has a SKILL.md" scan.
export VERIFY_COMPAT_TABLE_PATH="$repo_root/skills/check-python-compat/references/compat-table.md"

mkdir -p "$scratch/skills/missing-skill-md"
actual=0
out=$(cd "$scratch" && ./dev/bin/release-checks 2>&1) || actual=$?
if [ "$actual" -eq 1 ] && [[ "$out" == *"missing SKILL.md"* ]]; then
  pass=$((pass + 1))
else
  fail_test "release-checks exits 1 when a skill has no SKILL.md (got exit $actual)"
  printf '%s\n' "$out" >&2
fi

rm -rf "$scratch/skills/missing-skill-md"
make_skill "$scratch/skills/ok" "ok"
actual=0
out=$(cd "$scratch" && ./dev/bin/release-checks 2>&1) || actual=$?
if [ "$actual" -eq 0 ]; then
  pass=$((pass + 1))
else
  fail_test "release-checks exits 0 when every skill has a valid SKILL.md (got exit $actual)"
  printf '%s\n' "$out" >&2
fi

# --- manifest version comparison (.github/workflows/lint.yml step) --------
check_manifest_versions() {
  local plugin_json="$1" marketplace_json="$2"
  local plugin_version marketplace_version
  plugin_version=$(jq -r '.version' "$plugin_json")
  marketplace_version=$(jq -r '.plugins[0].version' "$marketplace_json")
  [ "$plugin_version" = "$marketplace_version" ]
}

manifest_dir="$tmp_dir/manifests"
mkdir -p "$manifest_dir"
printf '{"version": "1.2.3"}' >"$manifest_dir/plugin.json"
printf '{"plugins": [{"version": "1.2.3"}]}' >"$manifest_dir/marketplace-match.json"
printf '{"plugins": [{"version": "9.9.9"}]}' >"$manifest_dir/marketplace-drift.json"

if check_manifest_versions "$manifest_dir/plugin.json" "$manifest_dir/marketplace-match.json"; then
  pass=$((pass + 1))
else
  fail_test "matching plugin/marketplace versions are accepted"
fi

if ! check_manifest_versions "$manifest_dir/plugin.json" "$manifest_dir/marketplace-drift.json"; then
  pass=$((pass + 1))
else
  fail_test "a plugin/marketplace version drift is detected"
fi

# --- the real repo manifests agree today ------------------------------------
if check_manifest_versions "$repo_root/.claude-plugin/plugin.json" "$repo_root/.claude-plugin/marketplace.json"; then
  pass=$((pass + 1))
else
  fail_test "the repo's own plugin.json and marketplace.json versions agree"
fi

echo "lint-skills.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
