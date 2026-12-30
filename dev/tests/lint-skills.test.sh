#!/usr/bin/env bash
# Regression tests for dev/bin/lint-skills (the R1-R9 review findings) and
# for each gate of dev/bin/release-checks: SKILL.md present, lint-skills,
# check-catalog, manifests parse and agree on the version, verify-compat,
# hooks.test.sh, delivery.test.sh, rulings.test.sh. The first cases previously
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
make_skill "$r4_root" "skill" $'See `scripts/a#b.sh` for details.'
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

# --- R6: the skill file must be named exactly SKILL.md ----------------------
# A lowercase-only skill.md loads on case-insensitive macOS and not on a
# case-sensitive host (batch 202612130934, deferred finding R4).
r6_root="$tmp_dir/r6"
make_skill "$r6_root/lower" "lower" "" "skill.md"
assert_exit "a lowercase-only skill.md fails the lint" 1 "$lint_skills" "$r6_root"
assert_output_contains "a lowercase-only skill.md is named in the violation" \
  "lower/skill.md: the skill file must be named exactly SKILL.md" "$lint_skills" "$r6_root"

# --- R7: an unclosed frontmatter block is a violation -----------------------
r7_root="$tmp_dir/r7"
mkdir -p "$r7_root/open"
printf -- '---\nname: open\ndescription: Use when testing.\n\n# Body\n' >"$r7_root/open/SKILL.md"
assert_exit "an unclosed frontmatter block fails the lint" 1 "$lint_skills" "$r7_root"
assert_output_contains "an unclosed frontmatter block is named in the violation" \
  "open/SKILL.md: frontmatter must open" "$lint_skills" "$r7_root"

# A "---" rule in the prose must not count as the closing line.
r8_root="$tmp_dir/r8"
mkdir -p "$r8_root/ruled"
printf -- '---\nname: ruled\ndescription: Use when testing.\n\nProse starts here.\n\n---\n\nMore prose.\n' \
  >"$r8_root/ruled/SKILL.md"
assert_exit "a rule in the prose does not close the frontmatter block" 1 "$lint_skills" "$r8_root"

# The block must open on line 1.
r9_root="$tmp_dir/r9"
mkdir -p "$r9_root/late"
printf -- '\n---\nname: late\ndescription: Use when testing.\n---\n' >"$r9_root/late/SKILL.md"
assert_output_contains "a frontmatter block that opens after line 1 is a violation" \
  "late/SKILL.md: frontmatter must open" "$lint_skills" "$r9_root"

# --- each content rule fails the lint on a fixture that breaks only it ------
assert_lint_fails() {
  local desc="$1" needle="$2" root="$3"
  assert_exit "$desc fails the lint" 1 "$lint_skills" "$root"
  assert_output_contains "$desc is named in the violation" "$needle" "$lint_skills" "$root"
}

trigger_root="$tmp_dir/no-trigger"
mkdir -p "$trigger_root/untriggered"
printf -- '---\nname: untriggered\ndescription: Helps with testing.\n---\n' \
  >"$trigger_root/untriggered/SKILL.md"
assert_lint_fails "a description without \"Use when\"" \
  "untriggered/SKILL.md: description does not start with a trigger-led phrase" "$trigger_root"

# "Use when " plus 242 characters is 251, one over the limit.
long_root="$tmp_dir/long-description"
mkdir -p "$long_root/wordy"
printf -- '---\nname: wordy\ndescription: Use when %s\n---\n' "$(printf 'x%.0s' {1..242})" \
  >"$long_root/wordy/SKILL.md"
assert_lint_fails "a description over 250 characters" \
  "wordy/SKILL.md: description is 251 chars, exceeds 250" "$long_root"

ref_root="$tmp_dir/dangling-reference"
make_skill "$ref_root/dangling" "dangling" $'See `references/missing.md` for details.'
assert_lint_fails "a backticked references/ path that does not exist" \
  "dangling/SKILL.md: reference 'references/missing.md' does not resolve" "$ref_root"

slash_root="$tmp_dir/slash-command"
make_skill "$slash_root/selfcall" "selfcall" $'Run `/selfcall` first.'
assert_lint_fails "a slash command for the skill's own name" \
  "selfcall/SKILL.md: found slash-command invocation '/selfcall'" "$slash_root"

skip_root="$tmp_dir/skipped-level"
make_skill "$skip_root/skipper" "skipper" "## Top
#### Deep"
assert_lint_fails "a skipped heading level" \
  "skipper/SKILL.md: heading level skips from 2 to 4" "$skip_root"

digit_root="$tmp_dir/bare-digit"
make_skill "$digit_root/numbered" "numbered" "## Steps
### 1. First
#### 2. Second"
assert_lint_fails "a bare-digit sibling at another level" \
  "numbered/SKILL.md: numbered heading \"2. Second\" at line 7 is level 4" "$digit_root"

# --- a facts-checked stamp is a real date, at most 365 days old -------------
# LINT_SKILLS_TODAY fixes "today", so no case depends on the day it runs.
unset LINT_SKILLS_TODAY

stamp() {
  printf '<!-- facts checked: %s -->' "$1"
}

# Passes when one output line holds both the SKILL.md path and "facts checked".
assert_stamp_violation() {
  local desc="$1" path="$2" line
  shift 2
  while IFS= read -r line; do
    if [[ "$line" == *"$path"* && "$line" == *"facts checked"* ]]; then
      pass=$((pass + 1))
      return
    fi
  done < <("$@" 2>&1 || true)
  fail_test "$desc (expected a 'facts checked' line naming $path)"
}

# $2 is today, $3 is the stamp date, $4 is the expected exit status.
assert_stamp() {
  local desc="$1" today="$2" date="$3" want="$4" root
  root=$(mktemp -d "$tmp_dir/stamp.XXXXXX")
  make_skill "$root/dated" "dated" "$(stamp "$date")"
  assert_exit "$desc" "$want" env LINT_SKILLS_TODAY="$today" "$lint_skills" "$root"
  if [ "$want" -ne 0 ]; then
    assert_stamp_violation "$desc: violation line" "$root/dated/SKILL.md" \
      env LINT_SKILLS_TODAY="$today" "$lint_skills" "$root"
  fi
}

assert_stamp "a stamp 366 days old fails" 2027-03-01 2026-02-28 1
assert_stamp "a stamp 10 days old passes" 2027-03-01 2027-02-19 0
assert_stamp "a stamp exactly 365 days old passes" 2027-03-01 2026-03-01 0
assert_stamp "a stamp 365 days old across a leap day passes" 2028-03-01 2027-03-02 0
assert_stamp "a stamp 366 days old across a leap day fails" 2028-03-01 2027-03-01 1
assert_stamp "a stamp is aged against LINT_SKILLS_TODAY, not the clock: old" \
  2031-07-10 2026-12-22 1
assert_stamp "a stamp is aged against LINT_SKILLS_TODAY, not the clock: fresh" \
  2019-07-10 2019-07-01 0
assert_stamp "a stamp with month 13 and day 40 fails" 2027-01-01 2026-13-40 1
assert_stamp "a stamp of 30 February fails" 2026-03-10 2026-02-30 1
assert_stamp "a stamp of 29 February in a common year fails" 2027-03-10 2027-02-29 1
assert_stamp "a stamp of 29 February in a leap year passes" 2028-03-10 2028-02-29 0

clock_root="$tmp_dir/stamp-clock"
make_skill "$clock_root/ancient" "ancient" "$(stamp 2000-01-01)"
assert_exit "without LINT_SKILLS_TODAY an ancient stamp fails on the system clock" \
  1 "$lint_skills" "$clock_root"

# Only the exact stamp form counts; other dated text is not a stamp.
unstamped_root="$tmp_dir/stamp-none"
make_skill "$unstamped_root/plain" "plain"
make_skill "$unstamped_root/reviewed" "reviewed" "<!-- facts reviewed: 2000-01-01 -->"
make_skill "$unstamped_root/prose" "prose" "The facts checked on 2000-01-01 were few."
assert_exit "skills with no stamp pass" \
  0 env LINT_SKILLS_TODAY=2027-03-01 "$lint_skills" "$unstamped_root"

# Every skill is checked, and only the stale ones are named.
mixed_root="$tmp_dir/stamp-mixed"
make_skill "$mixed_root/api" "api" "$(stamp 2027-02-19)"
make_skill "$mixed_root/api-v2" "api-v2" "$(stamp 2025-01-15)"
make_skill "$mixed_root/cli" "cli"
make_skill "$mixed_root/web" "web" "## Top

$(stamp 2024-06-30)"
mixed_lint=(env LINT_SKILLS_TODAY=2027-03-01 "$lint_skills" "$mixed_root")
assert_exit "stale stamps among fresh skills fail the lint" 1 "${mixed_lint[@]}"
assert_stamp_violation "a stale stamp in a middle skill is named" \
  "$mixed_root/api-v2/SKILL.md" "${mixed_lint[@]}"
assert_stamp_violation "a stale stamp in the last skill is named" \
  "$mixed_root/web/SKILL.md" "${mixed_lint[@]}"
assert_output_not_contains "a fresh stamp is not named" \
  "$mixed_root/api/SKILL.md" "${mixed_lint[@]}"

# Every stamp line in a file is checked, not only the first or the last.
assert_second_stamp() {
  local desc="$1" first="$2" second="$3" root
  root=$(mktemp -d "$tmp_dir/stamps.XXXXXX")
  make_skill "$root/twice" "twice" "$(stamp "$first")

$(stamp "$second")"
  assert_exit "$desc" 1 env LINT_SKILLS_TODAY=2027-03-01 "$lint_skills" "$root"
  assert_stamp_violation "$desc: violation line" "$root/twice/SKILL.md" \
    env LINT_SKILLS_TODAY=2027-03-01 "$lint_skills" "$root"
}

assert_second_stamp "a stale stamp after a fresh one fails" 2027-02-19 2025-01-15
assert_second_stamp "a stale stamp before a fresh one fails" 2025-01-15 2027-02-19

# --- a bad LINT_SKILLS_TODAY is reported by name ----------------------------
# One run must exit non-zero and print the variable and its value on one line.
assert_bad_today() {
  local desc="$1" value="$2" root="$3" actual=0 out line
  out=$(env LINT_SKILLS_TODAY="$value" "$lint_skills" "$root" 2>&1) || actual=$?
  while IFS= read -r line; do
    if [ "$actual" -ne 0 ] && [[ "$line" == *LINT_SKILLS_TODAY* && "$line" == *"$value"* ]]; then
      pass=$((pass + 1))
      return
    fi
  done <<<"$out"
  fail_test "$desc (got exit $actual, expected a line naming LINT_SKILLS_TODAY and '$value')"
  printf '%s\n' "$out" >&2
}

today_root="$tmp_dir/today-stamped"
make_skill "$today_root/dated" "dated" "$(stamp 2027-02-19)"

for value in yesterday 20270301 2027/03/01 2027-3-01 2027-03-1 2027-03-01x x2027-03-01; do
  assert_bad_today "LINT_SKILLS_TODAY '$value' is rejected as malformed" "$value" "$today_root"
done
for value in 2027-02-30 2027-02-29 2027-04-31 2027-13-01 2027-00-10 2027-03-00; do
  assert_bad_today "LINT_SKILLS_TODAY '$value' is rejected as no calendar date" \
    "$value" "$today_root"
done
assert_bad_today "a malformed LINT_SKILLS_TODAY fails even with no stamp to age" \
  tomorrow "$unstamped_root"
assert_bad_today "an impossible LINT_SKILLS_TODAY fails even with no stamp to age" \
  2026-02-30 "$unstamped_root"
assert_exit "a leap day is a valid LINT_SKILLS_TODAY" \
  0 env LINT_SKILLS_TODAY=2028-02-29 "$lint_skills" "$unstamped_root"

# --- a stamp quoted inside a prose line is not a stamp ----------------------
quoted_root="$tmp_dir/stamp-quoted"
make_skill "$quoted_root/old" "old" "Old example: $(stamp 2000-01-01)"
make_skill "$quoted_root/future" "future" "Write $(stamp 2062-12-22) at the end."
make_skill "$quoted_root/impossible" "impossible" "- Never write $(stamp 2026-13-40) here."
make_skill "$quoted_root/mistyped" "mistyped" "Wrong form: <!--facts checked: 2026-12-2--> fails."
make_skill "$quoted_root/ticked" "ticked" "Use \`$(stamp 2001-05-05)\` as the form."
assert_exit "stamp forms quoted in prose lines pass, whatever their date" \
  0 env LINT_SKILLS_TODAY=2027-03-01 "$lint_skills" "$quoted_root"

# --- mistyped and future-dated stamps ---------------------------------------
# Passes when exactly one output line holds both the path and "facts checked".
assert_one_stamp_line() {
  local desc="$1" path="$2" line count=0
  shift 2
  while IFS= read -r line; do
    if [[ "$line" == *"$path"* && "$line" == *"facts checked"* ]]; then
      count=$((count + 1))
    fi
  done < <("$@" 2>&1 || true)
  if [ "$count" -eq 1 ]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (expected 1 'facts checked' line naming $path, got $count)"
  fi
}

# $2 is today, $3 is the whole skill body, which holds one bad stamp line.
assert_bad_stamp() {
  local desc="$1" today="$2" body="$3" root
  root=$(mktemp -d "$tmp_dir/bad-stamp.XXXXXX")
  make_skill "$root/dated" "dated" "$body"
  assert_exit "$desc" 1 env LINT_SKILLS_TODAY="$today" "$lint_skills" "$root"
  assert_one_stamp_line "$desc: violation line" "$root/dated/SKILL.md" \
    env LINT_SKILLS_TODAY="$today" "$lint_skills" "$root"
}

for line in \
  '<!-- facts checked: 2027-02-2 -->' \
  '<!-- facts checked: 2027-2-19 -->' \
  '<!--facts checked: 2027-02-19-->' \
  '<!-- facts checked: 2027-02-19-->' \
  '<!--  facts checked: 2027-02-19 -->' \
  '<!-- facts checked 2027-02-19 -->' \
  '<!-- facts checked: 2027/02/19 -->' \
  '<!-- facts checked: -->' \
  '<!-- facts checked: 2027-02-19' \
  '<!-- facts checked: 2027-02-19 --> and more' \
  '<!-- facts checked: 2027-02-19 --> '; do
  assert_bad_stamp "the mistyped stamp line '$line' fails" 2027-03-01 "$line"
done
assert_bad_stamp "a mistyped stamp after a fresh one fails" 2027-03-01 "$(stamp 2027-02-19)

<!-- facts checked: 2027-02-2 -->"
assert_bad_stamp "a stale stamp line after a quoted one still fails" 2027-03-01 \
  "Old example: $(stamp 2001-05-05)

$(stamp 2025-01-15)"
assert_bad_stamp "a stale indented stamp line fails" 2027-03-01 "- item

  $(stamp 2025-01-15)"

assert_stamp "a stamp dated today passes" 2027-03-01 2027-03-01 0
assert_stamp "a stamp dated today passes at a year end" 2029-12-31 2029-12-31 0
assert_bad_stamp "a stamp dated tomorrow fails" 2027-03-01 "$(stamp 2027-03-02)"
assert_bad_stamp "a stamp dated tomorrow across a year end fails" 2029-12-31 "$(stamp 2030-01-01)"
assert_bad_stamp "a stamp with a mistyped far-future year fails" 2027-03-01 "$(stamp 2062-12-22)"
assert_bad_stamp "a future stamp after a fresh one fails" 2027-03-01 "$(stamp 2027-02-19)

$(stamp 2027-04-01)"

future_clock_root="$tmp_dir/stamp-future-clock"
make_skill "$future_clock_root/ahead" "ahead" "$(stamp 2999-01-01)"
assert_exit "without LINT_SKILLS_TODAY a far-future stamp fails on the system clock" \
  1 "$lint_skills" "$future_clock_root"
assert_one_stamp_line "a far-future stamp on the system clock is named" \
  "$future_clock_root/ahead/SKILL.md" "$lint_skills" "$future_clock_root"

# --- the repo's own skills/ still lints clean ------------------------------
assert_exit "the repo's real skills/ directory lints clean" 0 "$lint_skills" "$repo_root/skills"

# --- release-checks: each of its gates fails the run -----------------------
# The scratch repo carries the real scripts, manifests, hook files and compat
# table. verify_compat_probes.py reads the table under its own repo root, so
# the copy sits at the same path, inside a valid skill.
scratch="$tmp_dir/scratch-repo"
mkdir -p "$scratch/dev/bin" "$scratch/.claude-plugin" "$scratch/hooks" \
  "$scratch/skills/check-python-compat/references"
cp "$lint_skills" "$release_checks" "$repo_root/dev/bin/check-catalog" \
  "$repo_root/dev/bin/verify-compat" "$repo_root/dev/bin/verify_compat_probes.py" \
  "$scratch/dev/bin/"
chmod +x "$scratch/dev/bin/lint-skills" "$scratch/dev/bin/release-checks" \
  "$scratch/dev/bin/check-catalog" "$scratch/dev/bin/verify-compat"
cp "$repo_root/.claude-plugin/plugin.json" "$repo_root/.claude-plugin/marketplace.json" \
  "$scratch/.claude-plugin/"
cp "$repo_root/hooks/hooks.json" "$repo_root/hooks/inject_doctrine.py" \
  "$repo_root/hooks/deliver_rulings.py" "$scratch/hooks/"
cp "$repo_root/skills/check-python-compat/references/compat-table.md" \
  "$scratch/skills/check-python-compat/references/"
make_skill "$scratch/skills/check-python-compat" "check-python-compat"
scratch_readme="## What's inside

| Skill | Covers |
| --- | --- |
| \`check-python-compat\` | Testing. |"
printf '%s\n' "$scratch_readme" >"$scratch/README.md"
# The scratch repo has only the hook files that check-catalog reads and no full
# skills/, so the three test scripts that release-checks runs are passing stubs.
mkdir -p "$scratch/dev/tests"
for stub in hooks.test.sh delivery.test.sh rulings.test.sh; do
  printf '#!/usr/bin/env bash\nexit 0\n' >"$scratch/dev/tests/$stub"
  chmod +x "$scratch/dev/tests/$stub"
done

# Runs the scratch release-checks from this directory, not from the scratch
# root: the script must change to its own repo root. $2 is "pass" or "fail";
# $3 is text that a failing run must print.
assert_release_checks() {
  local desc="$1" want="$2" needle="${3:-}" actual=0 out
  out=$("$scratch/dev/bin/release-checks" 2>&1) || actual=$?
  if { [ "$want" = pass ] && [ "$actual" -eq 0 ]; } \
    || { [ "$want" = fail ] && [ "$actual" -ne 0 ] && [[ "$out" == *"$needle"* ]]; }; then
    pass=$((pass + 1))
  else
    fail_test "$desc (got exit $actual)"
    printf '%s\n' "$out" >&2
  fi
}

# One name sorts before the valid skill and one after it: every directory counts.
for missing in a-missing z-missing; do
  mkdir -p "$scratch/skills/$missing"
  assert_release_checks "release-checks fails when skill $missing has no SKILL.md" fail \
    "$missing/ missing SKILL.md"
  rm -rf "$scratch/skills/$missing"
done

make_skill "$scratch/skills/bad-name" "other-name"
assert_release_checks "release-checks fails on a lint-skills violation" fail \
  "does not match directory 'bad-name'"
rm -rf "$scratch/skills/bad-name"

# The extra row's name is a prefix of a real skill, so only an exact match fails it.
printf '%s\n' "$scratch_readme" "| \`check-python\` | Testing. |" >"$scratch/README.md"
assert_release_checks "release-checks fails on a README row for a skill that does not exist" fail \
  "table row 'check-python' names no directory"
printf '%s\n' "$scratch_readme" >"$scratch/README.md"

printf '{"plugins": [{"version": "9.9.9"}]}' >"$scratch/.claude-plugin/marketplace.json"
assert_release_checks "release-checks fails on a plugin/marketplace version drift" fail \
  "version drift"

plugin_version=$(jq -er '.version' "$scratch/.claude-plugin/plugin.json")
printf '{"plugins": [{"version": "%s"}]}' "${plugin_version%.*}.$((${plugin_version##*.} + 1))" \
  >"$scratch/.claude-plugin/marketplace.json"
assert_release_checks "release-checks fails on a drift in the patch number only" fail \
  "version drift"

printf '{"plugins": ['>"$scratch/.claude-plugin/marketplace.json"
assert_release_checks "release-checks fails on a manifest that does not parse" fail \
  "marketplace.json does not parse"

printf '{"plugins": [{}]}' >"$scratch/.claude-plugin/marketplace.json"
assert_release_checks "release-checks fails when only marketplace.json carries no version" fail \
  "no version in marketplace.json"

# Two missing versions are equal as text ("null"); they must not pass.
printf '{}' >"$scratch/.claude-plugin/plugin.json"
assert_release_checks "release-checks fails when the manifests carry no version" fail \
  "no version in plugin.json"
cp "$repo_root/.claude-plugin/plugin.json" "$repo_root/.claude-plugin/marketplace.json" \
  "$scratch/.claude-plugin/"

# The compat table disagrees with a probe: the verify-compat gate must fail.
scratch_table="$scratch/skills/check-python-compat/references/compat-table.md"
sed 's/^## Added in 3\.14 (unavailable on 3\.11, 3\.12, 3\.13)$/## Added in 3.13 (unavailable on 3.11, 3.12)/' \
  "$repo_root/skills/check-python-compat/references/compat-table.md" >"$scratch_table"
assert_release_checks "release-checks fails when the compat table disagrees with a probe" fail \
  "TABLE MISMATCH: pep758-except-syntax:"
cp "$repo_root/skills/check-python-compat/references/compat-table.md" "$scratch_table"

# The exit status alone must fail the run, whatever the script prints.
for gate in check-catalog:CATALOG-MARKER lint-skills:LINT-MARKER verify-compat:COMPAT-MARKER; do
  script="${gate%%:*}"
  marker="${gate#*:}"
  printf '#!/usr/bin/env bash\necho %s\nexit 1\n' "$marker" >"$scratch/dev/bin/$script"
  assert_release_checks "release-checks fails when $script exits 1" fail "$marker"
  cp "$repo_root/dev/bin/$script" "$scratch/dev/bin/$script"
done

# Exit 3: any non-zero status must fail the run, not only 1.
printf '#!/usr/bin/env bash\necho HOOKS-TEST-MARKER\nexit 3\n' >"$scratch/dev/tests/hooks.test.sh"
assert_release_checks "release-checks fails when hooks.test.sh fails" fail "HOOKS-TEST-MARKER"
printf '#!/usr/bin/env bash\nexit 0\n' >"$scratch/dev/tests/hooks.test.sh"

printf '#!/usr/bin/env bash\necho DELIVERY-TEST-MARKER\nexit 3\n' >"$scratch/dev/tests/delivery.test.sh"
assert_release_checks "release-checks fails when delivery.test.sh fails" fail "DELIVERY-TEST-MARKER"
printf '#!/usr/bin/env bash\nexit 0\n' >"$scratch/dev/tests/delivery.test.sh"

printf '#!/usr/bin/env bash\necho RULINGS-TEST-MARKER\nexit 3\n' >"$scratch/dev/tests/rulings.test.sh"
assert_release_checks "release-checks fails when rulings.test.sh fails" fail "RULINGS-TEST-MARKER"
printf '#!/usr/bin/env bash\nexit 0\n' >"$scratch/dev/tests/rulings.test.sh"

assert_release_checks "release-checks passes when every gate is clean" pass

echo "lint-skills.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
