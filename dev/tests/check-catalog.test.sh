#!/usr/bin/env bash
# Tests for dev/bin/check-catalog: the README skill table, the quoted trigger
# phrases, the manifest descriptions and the hook file. Each case breaks one
# thing in a fresh copy of a clean fixture tree.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
check_catalog="$repo_root/dev/bin/check-catalog"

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

# Compares the exit code and the whole stdout. Line order is not part of the
# contract, so both sides are sorted.
assert_stdout() {
  local desc="$1" expected_exit="$2" expected="$3"
  shift 3
  local actual=0 out
  out=$("$@" 2>"$tmp_dir/stderr") || actual=$?
  if [ "$actual" -eq "$expected_exit" ] \
    && [ "$(LC_ALL=C sort <<<"$out")" = "$(LC_ALL=C sort <<<"$expected")" ]; then
    pass=$((pass + 1))
  else
    fail_test "$desc (expected exit $expected_exit, got $actual)"
    printf 'expected stdout:\n%s\nactual stdout:\n%s\nstderr:\n%s\n' \
      "$expected" "$out" "$(<"$tmp_dir/stderr")" >&2
  fi
}

# The current fixture tree passes and reports $2 skills.
assert_clean() {
  assert_stdout "$1" 0 "check-catalog: $2 skills, 0 catalog violations" "$check_catalog" "$tree"
}

# The current fixture tree has exactly the violations in $2, one on each line.
assert_violations() {
  assert_stdout "$1" 1 "$2" "$check_catalog" "$tree"
}

# For a violation whose reason text is free, or that can bring others with it.
assert_rejects() {
  local desc="$1" needle="$2"
  assert_exit "$desc exits 1" 1 "$check_catalog" "$tree"
  assert_output_contains "$desc is named in the violation" "$needle" "$check_catalog" "$tree"
  assert_output_not_contains "$desc gives no traceback" "Traceback" "$check_catalog" "$tree"
}

# --- fixture builders -------------------------------------------------------
# $2 is the text that follows the separator line. The tables in the other two
# sections, and the prose line with a pipe, must not count.
write_readme() {
  {
    cat <<'EOF'
# Demo

## Install

| Step | Command |
|---|---|
| `installer` | "not a phrase" |

## What's inside

Each skill picks one side | never both.

| Skill | Use it for |
|:---|---:|
EOF
    printf '%s\n' "$2"
    cat <<'EOF'

## Later

| `elsewhere` | not a skill row |
EOF
  } >"$1/README.md"
}

# $3 is the whole description line. The body repeats the key, so a reader that
# does not stop at the end of the frontmatter finds the wrong text.
write_skill() {
  mkdir -p "$1/skills/$2"
  printf -- '---\nname: %s\n%s\n---\n\n# Body\n\ndescription: body words\n' "$2" "$3" \
    >"$1/skills/$2/SKILL.md"
}

alpha_row=$'| `alpha` | "first rule", "std::fmt" and "#[test]" |'
beta_row=$'| `beta` | "other topic" |'

# The path has a space: a hook command must be split before the plugin root
# goes into it.
clean="$tmp_dir/fixture trees/clean"
mkdir -p "$clean/skills/.hidden" "$clean/.claude-plugin" "$clean/hooks"
: >"$clean/skills/notes.md"
write_skill "$clean" alpha \
  'description: Use when the first rule applies, for std::fmt or "#[test]" code. # a comment'
write_readme "$clean" "$alpha_row"
cat >"$clean/.claude-plugin/plugin.json" <<'EOF'
{"name": "demo", "description": "Rulings and build minimalism."}
EOF
cat >"$clean/.claude-plugin/marketplace.json" <<'EOF'
{
  "description": "A top-level text without the word.",
  "plugins": [
    {"name": "demo", "description": "Rulings and build minimalism."},
    {"name": "extra", "description": "More minimalism for all."}
  ]
}
EOF
cat >"$clean/hooks/hooks.json" <<'EOF'
{"hooks": {"SessionStart": [{"hooks": [
  {"type": "command", "command": "python3 -I ${CLAUDE_PLUGIN_ROOT}/hooks/demo.py"}
]}]}}
EOF
: >"$clean/hooks/demo.py"

# Points $tree at a fresh copy of the clean tree.
new_tree() {
  tree="$tmp_dir/fixture trees/$1"
  cp -R "$clean" "$tree"
}

add_beta() {
  write_skill "$tree" beta "description: Use when the other topic comes up."
}

# --- clean trees ------------------------------------------------------------
tree="$clean"
assert_clean "a clean tree with one skill passes" 1

new_tree two-skills
add_beta
write_readme "$tree" "$alpha_row"$'\n'"$beta_row"
assert_clean "a clean tree with two skills passes and counts both" 2

new_tree pipe-free-valid
add_beta
write_readme "$tree" "$alpha_row"$'\n`beta` | "other topic"'
assert_clean "a row with no outer pipes counts for its skill" 2

# --- rule 1: rows -----------------------------------------------------------
# "alph" is part of the text of the alpha row, but it has no row.
new_tree missing-row
write_skill "$tree" alph "description: Use when testing."
assert_violations "a skill with no row is a violation" \
  "README.md: no table row for skill 'alph'"

new_tree extra-row
write_readme "$tree" "$alpha_row"$'\n| `alpha-two` | text |'
assert_violations "a row that names no skill directory is a violation" \
  "README.md: table row 'alpha-two' names no directory under skills/"

new_tree file-row
write_readme "$tree" "$alpha_row"$'\n| `notes.md` | text |'
assert_violations "a row that names a plain file under skills/ is a violation" \
  "README.md: table row 'notes.md' names no directory under skills/"

new_tree duplicate-row
write_readme "$tree" "$alpha_row"$'\n| `alpha` | again |'
assert_violations "two rows for one skill are a violation" \
  "README.md: more than one table row for skill 'alpha'"

new_tree no-backticks
write_readme "$tree" "| alpha | text |"
assert_violations "a row whose name has no backticks counts for no skill" \
  "README.md: table row has no backticked skill name: | alpha | text |
README.md: no table row for skill 'alpha'"

for row in $'| `alpha` and `beta` | text |' $'| **`alpha`** | text |' "| | text |"; do
  rm -rf "$tmp_dir/fixture trees/bad-first-cell"
  new_tree bad-first-cell
  write_readme "$tree" "$alpha_row"$'\n'"$row"
  assert_violations "a first cell that is not exactly one backticked name is a violation: $row" \
    "README.md: table row has no backticked skill name: $row"
done

new_tree pipe-free-extra
write_readme "$tree" "$alpha_row"$'\n`ghost` | text'
assert_violations "a row with no leading pipe that names no directory is a violation" \
  "README.md: table row 'ghost' names no directory under skills/"

new_tree row-after-blank
add_beta
write_readme "$tree" "$alpha_row"$'\n\n'"$beta_row"
assert_violations "a row after a blank line is outside the table and counts for no skill" \
  "README.md: table row outside the skill table: $beta_row
README.md: no table row for skill 'beta'"

new_tree row-after-subheading
write_readme "$tree" "$alpha_row"$'\n\n### More\n\n| `alpha` | again |'
assert_violations "a level-3 heading does not end the section" \
  $'README.md: table row outside the skill table: | `alpha` | again |'

new_tree no-table
printf "# Demo\n\n## What's inside\n\nProse only.\n\n## Later\n\n| Skill | Use |\n|---|---|\n%s\n" \
  "$alpha_row" >"$tree/README.md"
assert_rejects "a section with no table" \
  "README.md: no skill table under \"## What's inside\""

new_tree missing-readme
rm "$tree/README.md"
assert_rejects "a missing README.md" "README.md: "

new_tree no-section
printf '# Demo\n\n## Later\n\n| Skill | Use |\n|---|---|\n%s\n' "$alpha_row" >"$tree/README.md"
assert_rejects "a README with no What's inside heading" \
  "README.md: no skill table under \"## What's inside\""

# Both paths are directories on disk, but neither is a skill.
for name in ../hooks .hidden; do
  rm -rf "$tmp_dir/fixture trees/not-a-skill"
  new_tree not-a-skill
  write_readme "$tree" "$alpha_row"$'\n| `'"$name"$'` | text |'
  assert_violations "a row that names a directory that is not a skill is a violation: $name" \
    "README.md: table row '$name' names no directory under skills/"
done

# --- rule 2: phrases --------------------------------------------------------
# "body words" is in the skill body only. "First rule" differs in case only.
for phrase in "absent words" "body words" "First rule"; do
  rm -rf "$tmp_dir/fixture trees/phrase"
  new_tree phrase
  write_readme "$tree" $'| `alpha` | "first rule", "'"$phrase"$'" |'
  assert_violations "a phrase that is not in the description is a violation: $phrase" \
    "README.md: row 'alpha' phrase \"$phrase\" is not in the skill description"
done

new_tree unclosed-phrase-quote
write_readme "$tree" $'| `alpha` | "first rule", "absent words |'
assert_violations "an unpaired double quote in a row is a violation" \
  "README.md: row 'alpha' has an unpaired double quote"

new_tree phrase-of-other-skill
add_beta
write_readme "$tree" "$alpha_row"$'\n| `beta` | "other topic", "first rule" |'
assert_violations "a phrase is compared with the description of its own row's skill" \
  "README.md: row 'beta' phrase \"first rule\" is not in the skill description"

for gap in " " $'\t'; do
  rm -rf "$tmp_dir/fixture trees/yaml-comment"
  new_tree yaml-comment
  write_skill "$tree" alpha "description: Use when the first rule applies.${gap}# hidden words"
  write_readme "$tree" $'| `alpha` | "first rule", "hidden words" |'
  assert_violations "a phrase that is only in a YAML comment is a violation" \
    "README.md: row 'alpha' phrase \"hidden words\" is not in the skill description"
done

for quote in '"' "'"; do
  rm -rf "$tmp_dir/fixture trees/quoted"
  new_tree quoted
  write_skill "$tree" alpha "description: ${quote}Use when the first rule applies.${quote}"
  write_readme "$tree" $'| `alpha` | "first rule", "absent words" |'
  assert_violations "a description in $quote quotes is a violation and its phrases are not checked" \
    "skills/alpha/SKILL.md: quoted description is not supported"
done

new_tree no-description
write_skill "$tree" alpha "license: MIT"
assert_rejects "a skill with no description in its frontmatter" \
  "skills/alpha/SKILL.md: no frontmatter description"

new_tree missing-skill-file
rm "$tree/skills/alpha/SKILL.md"
assert_rejects "a skill directory with no SKILL.md" \
  "skills/alpha/SKILL.md: no frontmatter description"

# The description is read for every row, also for a row with no phrase.
plain_row=$'| `alpha` | text with no phrase |'

new_tree plain-row-no-description
write_skill "$tree" alpha "license: MIT"
write_readme "$tree" "$plain_row"
assert_violations "a row with no phrase still needs a frontmatter description" \
  "skills/alpha/SKILL.md: no frontmatter description"

new_tree plain-row-missing-skill-file
rm "$tree/skills/alpha/SKILL.md"
write_readme "$tree" "$plain_row"
assert_violations "a row with no phrase still needs a SKILL.md" \
  "skills/alpha/SKILL.md: no frontmatter description"

new_tree plain-row-quoted
write_skill "$tree" alpha 'description: "Use when the first rule applies."'
write_readme "$tree" "$plain_row"
assert_violations "a row with no phrase still rejects a quoted description" \
  "skills/alpha/SKILL.md: quoted description is not supported"

new_tree late-frontmatter
write_readme "$tree" "$plain_row"
printf -- 'Prose first.\n---\nname: alpha\ndescription: Use when the first rule applies.\n---\n' \
  >"$tree/skills/alpha/SKILL.md"
assert_violations "a frontmatter block that opens after line 1 gives no description" \
  "skills/alpha/SKILL.md: no frontmatter description"

new_tree nested-description
write_readme "$tree" "$plain_row"
write_skill "$tree" alpha $'metadata:\n  description: Use when the first rule applies.'
assert_violations "an indented description key is not the skill description" \
  "skills/alpha/SKILL.md: no frontmatter description"

new_tree dashes-in-description
write_skill "$tree" alpha "description: Use when the first rule --- or the last words --- apply."
write_readme "$tree" $'| `alpha` | "first rule", "last words" |'
assert_clean "three dashes inside a description do not end the frontmatter" 1

# --- rule 3: manifests ------------------------------------------------------
for text in "Rulings only." "Rulings and build Minimalism."; do
  rm -rf "$tmp_dir/fixture trees/plugin-word"
  new_tree plugin-word
  printf '{"name": "minimalism", "description": "%s"}\n' "$text" >"$tree/.claude-plugin/plugin.json"
  assert_violations "a plugin.json description without the word is a violation: $text" \
    '.claude-plugin/plugin.json: plugin description does not contain "minimalism"'
done

# The top-level description has the word; it must not stand in for an entry.
for pair in "Rulings only.|Has minimalism." "Has minimalism.|Rulings only."; do
  rm -rf "$tmp_dir/fixture trees/marketplace-word"
  new_tree marketplace-word
  printf '{"description": "minimalism", "plugins": [{"description": "%s"}, {"description": "%s"}]}\n' \
    "${pair%%|*}" "${pair##*|}" >"$tree/.claude-plugin/marketplace.json"
  assert_violations "each marketplace plugin description needs the word: $pair" \
    '.claude-plugin/marketplace.json: plugin description does not contain "minimalism"'
done

for file in .claude-plugin/plugin.json .claude-plugin/marketplace.json hooks/hooks.json; do
  for text in '{"plugins": [' '[]'; do
    rm -rf "$tmp_dir/fixture trees/bad-json"
    new_tree bad-json
    printf '%s\n' "$text" >"$tree/$file"
    assert_rejects "$file with the content $text" "$file: "
  done
  new_tree "missing-${file##*/}"
  rm "$tree/$file"
  assert_rejects "a missing $file" "$file: "
done

new_tree plugin-no-description
printf '{"name": "minimalism"}\n' >"$tree/.claude-plugin/plugin.json"
assert_rejects "a plugin.json with no description key" ".claude-plugin/plugin.json: "

for text in '{}' '{"plugins": []}' '{"plugins": [{"name": "minimalism"}]}'; do
  rm -rf "$tmp_dir/fixture trees/marketplace-shape"
  new_tree marketplace-shape
  printf '%s\n' "$text" >"$tree/.claude-plugin/marketplace.json"
  assert_rejects "a marketplace.json with no plugin description: $text" \
    ".claude-plugin/marketplace.json: "
done

# --- rule 4: hook file ------------------------------------------------------
new_tree hooks-no-key
printf '{}\n' >"$tree/hooks/hooks.json"
assert_rejects "a hooks.json with no hooks object" "hooks/hooks.json: "

# An empty object or string iterates zero times, so it can pass for an empty array.
for text in '{"hooks": {"SessionStart": {}}}' '{"hooks": {"SessionStart": ""}}' \
  '{"hooks": {"SessionStart": [{"hooks": {}}]}}'; do
  rm -rf "$tmp_dir/fixture trees/hooks-not-a-list"
  new_tree hooks-not-a-list
  printf '%s\n' "$text" >"$tree/hooks/hooks.json"
  assert_rejects "a hooks.json with another type in place of an array: $text" "hooks/hooks.json: "
done

new_tree second-token
cat >"$tree/hooks/hooks.json" <<'EOF'
{"hooks": {"SessionStart": [{"hooks": [
  {"type": "command", "command": "python3 ${CLAUDE_PLUGIN_ROOT}/hooks/demo.py ${CLAUDE_PLUGIN_ROOT}/hooks/gone.py"}
]}]}}
EOF
assert_violations "every plugin-root token of one command is checked" \
  $'hooks/hooks.json: script path \'${CLAUDE_PLUGIN_ROOT}/hooks/gone.py\' does not exist'

new_tree directory-token
cat >"$tree/hooks/hooks.json" <<'EOF'
{"hooks": {"SessionStart": [{"hooks": [
  {"type": "command", "command": "python3 ${CLAUDE_PLUGIN_ROOT}/hooks"}
]}]}}
EOF
assert_violations "a directory is not a hook script" \
  $'hooks/hooks.json: script path \'${CLAUDE_PLUGIN_ROOT}/hooks\' does not exist'

new_tree missing-hook-script
rm "$tree/hooks/demo.py"
assert_violations "a hook command whose script is missing is a violation" \
  $'hooks/hooks.json: script path \'${CLAUDE_PLUGIN_ROOT}/hooks/demo.py\' does not exist'

# Only the last hook of the last event is broken. Its name starts with the
# name of a script that exists.
new_tree missing-later-script
cat >"$tree/hooks/hooks.json" <<'EOF'
{"hooks": {
  "SessionStart": [{"hooks": [
    {"type": "command", "command": "python3 -I \"${CLAUDE_PLUGIN_ROOT}/hooks/demo.py\""}
  ]}],
  "Stop": [
    {"hooks": [{"type": "command", "command": "no-such-tool hooks/not-checked.py"}]},
    {"hooks": [
      {"type": "command", "command": "python3 \"${CLAUDE_PLUGIN_ROOT}/hooks/demo.py\""},
      {"type": "command", "command": "python3 \"${CLAUDE_PLUGIN_ROOT}/hooks/demo.pyx\" --flag"}
    ]}
  ]
}}
EOF
assert_violations "every hook of every event is checked" \
  $'hooks/hooks.json: script path \'${CLAUDE_PLUGIN_ROOT}/hooks/demo.pyx\' does not exist'

new_tree unclosed-quote
cat >"$tree/hooks/hooks.json" <<'EOF'
{"hooks": {"SessionStart": [{"hooks": [{"type": "command", "command": "python3 'open"}]}]}}
EOF
assert_rejects "a hook command that does not split" "hooks/hooks.json: "

# --- more than one violation ------------------------------------------------
new_tree two-violations
add_beta
printf '{"description": "Rulings only."}\n' >"$tree/.claude-plugin/plugin.json"
assert_violations "two violations of different rules are reported in one run" \
  "README.md: no table row for skill 'beta'
.claude-plugin/plugin.json: plugin description does not contain \"minimalism\""

# An unreadable file must not hide the violations of the other files.
for file in README.md .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  for damage in missing malformed; do
    # README.md has no malformed form that is a parse error.
    if [ "$file $damage" = "README.md malformed" ]; then continue; fi
    rm -rf "$tmp_dir/fixture trees/unreadable"
    new_tree unreadable
    rm "$tree/$file" "$tree/hooks/demo.py"
    if [ "$damage" = malformed ]; then printf '{"plugins": [\n' >"$tree/$file"; fi
    assert_rejects "a $damage $file with a missing hook script" "$file: "
    assert_output_contains "a $damage $file does not hide a missing hook script" \
      $'hooks/hooks.json: script path \'${CLAUDE_PLUGIN_ROOT}/hooks/demo.py\' does not exist' \
      "$check_catalog" "$tree"
  done
done

new_tree unreadable-hooks
add_beta
printf '{"hooks": \n' >"$tree/hooks/hooks.json"
printf '{"description": "Rulings only."}\n' >"$tree/.claude-plugin/plugin.json"
assert_rejects "a malformed hooks.json with other violations" "hooks/hooks.json: "
assert_output_contains "a malformed hooks.json does not hide a missing row" \
  "README.md: no table row for skill 'beta'" "$check_catalog" "$tree"
assert_output_contains "a malformed hooks.json does not hide a manifest violation" \
  '.claude-plugin/plugin.json: plugin description does not contain "minimalism"' \
  "$check_catalog" "$tree"

# --- repo root --------------------------------------------------------------
# A copy of the script inside a broken tree, run from another directory.
new_tree default-root
add_beta
mkdir -p "$tree/dev/bin"
cp "$check_catalog" "$tree/dev/bin/check-catalog" || fail_test "dev/bin/check-catalog is missing"
cd "$tmp_dir"
assert_stdout "with no argument the root is two levels above the script" 1 \
  "README.md: no table row for skill 'beta'" "$tree/dev/bin/check-catalog"
assert_stdout "the argument replaces the default root" 0 \
  "check-catalog: 1 skills, 0 catalog violations" "$tree/dev/bin/check-catalog" "$clean"

echo "check-catalog.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
