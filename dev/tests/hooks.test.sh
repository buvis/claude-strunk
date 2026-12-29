#!/usr/bin/env bash
# Regression tests for the SessionStart doctrine hook (hooks/hooks.json,
# hooks/inject_doctrine.py) and for the scan command of the harvest-debt
# skill (PRD 00009-absorb-ponytail-essence-v1; batch 202612130934 deferred
# these tests). Both commands are read from the shipped files, so the tests
# run what a user gets. Needs jq, python3 and rg.
set -euo pipefail

# The owner's opt-out must not leak into the cases that expect the doctrine.
unset STRUNK_NO_DOCTRINE

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
doctrine="$repo_root/hooks/doctrine.txt"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

pass=0
fail=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

check() {
  local desc="$1"
  shift
  if "$@"; then
    pass=$((pass + 1))
  else
    fail_test "$desc"
  fi
}

contains() { [[ "$1" == *"$2"* ]]; }
lacks() { [[ "$1" != *"$2"* ]]; }

# --- the hook command, as Claude Code runs it -------------------------------
hook_command=$(jq -r --arg root "$repo_root" \
  '.hooks.SessionStart[0].hooks[0].command | sub("[$][{]CLAUDE_PLUGIN_ROOT[}]"; $root)' \
  "$repo_root/hooks/hooks.json")

hook_out=$(bash -c "$hook_command" </dev/null)
check "the hook prints the doctrine text" [ "$hook_out" = "$(cat "$doctrine")" ]

optout_out=$(STRUNK_NO_DOCTRINE=1 bash -c "$hook_command" </dev/null)
check "STRUNK_NO_DOCTRINE=1 prints nothing" [ -z "$optout_out" ]

doctrine_bytes=$(wc -c <"$doctrine")
check "the doctrine stays within its 600-byte budget (is $doctrine_bytes)" [ "$doctrine_bytes" -le 600 ]
check "the doctrine is not empty" [ -s "$doctrine" ]
non_ascii_bytes=$(LC_ALL=C tr -d '\000-\177' <"$doctrine" | wc -c)
check "the doctrine holds only ASCII bytes" [ "$non_ascii_bytes" -eq 0 ]

# An empty PYTHONPATH entry means the working directory. Without `-I`, Python
# imports a sitecustomize.py from there at session start.
planted="$tmp_dir/planted"
mkdir -p "$planted"
printf 'print("PLANTED")\n' >"$planted/sitecustomize.py"
planted_out=$(cd "$planted" && PYTHONPATH="/nonexistent:" bash -c "$hook_command" </dev/null)
check "the hook does not import Python files from the working directory" \
  [ "$planted_out" = "$(cat "$doctrine")" ]

# The hook fails open: without the doctrine file it prints nothing, exit 0.
mkdir -p "$tmp_dir/no-doctrine"
cp "$repo_root/hooks/inject_doctrine.py" "$tmp_dir/no-doctrine/"
missing_exit=0
missing_out=$(python3 -I "$tmp_dir/no-doctrine/inject_doctrine.py" 2>&1) || missing_exit=$?
check "a missing doctrine file gives exit 0 and no output" [ "$missing_exit:$missing_out" = "0:" ]

# --- the harvest-debt scan command, as the skill states it -------------------
scan_command=$(sed -n $'s/^`\\(rg -n .*\\)`$/\\1/p' "$repo_root/skills/harvest-debt/SKILL.md")
scan_lines=$(printf '%s\n' "$scan_command" | grep -c . || true)
check "harvest-debt states exactly one scan command" [ "$scan_lines" -eq 1 ]

fixture="$tmp_dir/harvest"
mkdir -p "$fixture/src/db/index" "$fixture/.github/workflows" "$fixture/.git" "$fixture/dev/bin"
: >"$fixture/src/empty.py"
scan_exit=0
hits=$(cd "$fixture" && eval "$scan_command") || scan_exit=$?
check "the scan reports no matches for empty input" [ "$scan_exit:$hits" = "1:" ]

# The marker words come from variables, so that a harvest-debt scan of this
# repo does not report the fixture lines below as debt.
s=strunk
p=ponytail
printf 'x = 1  # %s: global lock, per-account locks if throughput matters\n' "$s" >"$fixture/src/a.py"
printf '// %s: naive scan, index when slow\n' "$p" >"$fixture/src/b.js"
printf '/* %s: fixed width, fluid when mobile ships */\n' "$s" >"$fixture/src/c.css"
printf '<!-- %s: inline styles, extract when a second page exists -->\n' "$s" >"$fixture/src/d.html"
printf -- '-- %s: full scan, add an index past 10k rows\n' "$s" >"$fixture/src/e.sql"
printf '# %s: single job, split when it passes 10 minutes\n' "$s" >"$fixture/.github/workflows/ci.yml"
printf 'The %s: convention marks a shortcut. So does %s: in old repos.\n' "$s" "$p" >"$fixture/README.md"
printf '# %s: inside the git directory, never a ledger row\n' "$s" >"$fixture/.git/hook.py"
printf '    %s: docstring opener, no comment prefix at all\n' "$s" >"$fixture/src/f.py"
printf 'x = 2  # see ticket  %s: trailing marker after other comment text\n' "$s" >"$fixture/src/g.py"
printf '%s:\n' "$s" >"$fixture/src/h.yml"
printf 'def lookup():\n    """%s: linear scan up to 10k rows, index above 10k rows"""\n' "$s" >"$fixture/src/doc.py"
printf "    '''%s: fixed limit'''\n" "$p" >"$fixture/src/single.py"
printf '    r"""%s: fixed limit"""\n' "$p" >"$fixture/src/raw_double.py"
printf "    R'''%s: fixed limit'''\n" "$s" >"$fixture/src/raw_single.py"
printf '/*\n * %s: linear scan\n */\n' "$s" >"$fixture/src/star.c"
printf '# %s:linear scan\n' "$s" >"$fixture/src/compact.py"
printf '// %s:\n// linear scan\n// %s:\n// fixed limit\n' "$p" "$s" >"$fixture/src/db/index/wrapped.rs"
printf 'ignored.py\n' >"$fixture/.gitignore"
printf '# %s: linear scan\n' "$s" >"$fixture/src/ignored.py"
printf '# note: example\n' >"$fixture/src/unrelated.py"
printf '"# %s: example"\n' "$s" >"$fixture/src/example.py"
sed -n '1,2p' "$repo_root/dev/bin/release-checks" >"$fixture/dev/bin/release-checks"
printf '%s: true\n' "$s" >"$fixture/src/setting.yml"

scan_exit=0
hits=$(cd "$fixture" && eval "$scan_command") || scan_exit=$?
check "the scan completes without errors when markers exist" [ "$scan_exit" -eq 0 ]
for marked in src/a.py src/b.js src/c.css src/d.html src/e.sql .github/workflows/ci.yml src/f.py src/g.py; do
  check "the scan finds the marker in $marked" contains "$hits" "$marked:1:"
done
check "the scan leaves out prose that only names the convention" lacks "$hits" "README.md"
check "the scan leaves out the .git directory" lacks "$hits" ".git/hook.py"
check "the scan leaves out a bare YAML key with nothing after the colon" lacks "$hits" "h.yml"
check "the scan respects .gitignore" lacks "$hits" "src/ignored.py"
check "the scan leaves out unrelated labels" lacks "$hits" "src/unrelated.py"
for marked in src/doc.py:2 src/single.py:1 src/raw_double.py:1 src/raw_single.py:1 \
  src/star.c:2 src/compact.py:1 src/db/index/wrapped.rs:1 src/db/index/wrapped.rs:3 \
  src/example.py:1 dev/bin/release-checks:2 src/setting.yml:1; do
  line=$(sed -n "${marked##*:}p" "$fixture/${marked%:*}")
  check "the scan preserves the candidate at $marked" contains "$hits"$'\n' "$marked:$line"$'\n'
done

skill=$(<"$repo_root/skills/harvest-debt/SKILL.md")
check "each hit needs review" contains "$skill" "Treat every hit as a candidate."
check "the skill excludes false positives" contains "$skill" "Drop header prose, quoted examples and YAML settings"
check "a comment prefix does not prove debt" lacks "$skill" "always real debt"
check "a match does not guarantee a row" lacks "$skill" "Each hit is one ledger row"
# These rules wrap across lines in the skill, so match them unwrapped.
unwrapped=$(tr -s '[:space:]' ' ' <<<"$skill")
check "exclusions apply even after a comment prefix" \
  contains "$unwrapped" "Drop header prose, quoted examples and YAML settings even after a comment prefix."
check "shortcut notes are kept, including legacy notes without a trigger" \
  contains "$unwrapped" "Keep only notes that describe a shortcut in the code, including legacy notes without a trigger."

echo "hooks.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
