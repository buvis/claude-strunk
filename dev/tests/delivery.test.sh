#!/usr/bin/env bash
# Regression tests for the shipped PreToolUse ruling-delivery hook.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT

pass=0
fail=0

check() {
  local description="$1"
  shift
  if "$@"; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "FAIL: $description" >&2
  fi
}

hook_command=$(jq -er --arg root "$repo_root" \
  '.hooks.PreToolUse[] | select(.matcher == "Read|Edit|Write|MultiEdit") | .hooks[] | select(.type == "command") | .command | sub("[$][{]CLAUDE_PLUGIN_ROOT[}]"; $root)' \
  "$repo_root/hooks/hooks.json")
check "the hook is registered for the four file tools" \
  jq -e '.hooks.PreToolUse | any(.matcher == "Read|Edit|Write|MultiEdit")' "$repo_root/hooks/hooks.json" >/dev/null

expected_context() {
  python3 -I - "$repo_root" "$@" <<'PY'
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
sections = []
for skill in sys.argv[2:]:
    lines = (root / "skills" / skill / "SKILL.md").read_text(encoding="utf-8").splitlines(keepends=True)
    if not lines or lines[0].rstrip("\r\n") != "---":
        raise SystemExit(f"bad front matter: {skill}")
    end = next((i for i in range(1, len(lines)) if lines[i].rstrip("\r\n") == "---"), None)
    if end is None:
        raise SystemExit(f"unterminated front matter: {skill}")
    body = "".join(lines[end + 1:])
    if body.endswith("\n"):
        body = body[:-1]
    sections.append(f"Guidance for this file type, from the strunk `{skill}` skill:\n\n{body}")
print("\n\n".join(sections), end="")
PY
}

event() {
  local tool="$1" session="$2" path="$3" agent="${4-}"
  if [ "$#" -ge 4 ]; then
    jq -nc --arg tool "$tool" --arg session "$session" --arg path "$path" --arg agent "$agent" \
      '{tool_name:$tool,session_id:$session,agent_id:$agent,tool_input:{file_path:$path}}'
  else
    jq -nc --arg tool "$tool" --arg session "$session" --arg path "$path" \
      '{tool_name:$tool,session_id:$session,tool_input:{file_path:$path}}'
  fi
}

run_event() {
  local payload="$1" data_dir="$2"
  CLAUDE_PLUGIN_DATA="$data_dir" TMPDIR="$tmp_dir" bash -c "$hook_command" <<<"$payload"
}

assert_context() {
  local label="$1" output="$2" expected="$3" actual
  check "$label returns only the PreToolUse context fields" \
    jq -e 'keys == ["hookSpecificOutput"] and .hookSpecificOutput.hookEventName == "PreToolUse" and (.hookSpecificOutput | keys == ["additionalContext", "hookEventName"])' <<<"$output" >/dev/null
  actual=$(jq -er '.hookSpecificOutput.additionalContext' <<<"$output" 2>/dev/null) || actual=''
  check "$label" [ "$actual" = "$expected" ]
}

# Each registered file tool must deliver every mapped non-test extension.
for tool in Read Edit Write MultiEdit; do
  for ext in py pyi rs sh bash svelte css html vue; do
    case "$ext" in
      py|pyi) skills=(python-patterns) ;;
      rs) skills=(rust-patterns) ;;
      sh|bash) skills=(shell-patterns) ;;
      svelte) skills=(frontend-patterns web-patterns) ;;
      css|html|vue) skills=(web-patterns) ;;
    esac
    output=$(run_event "$(event "$tool" "map-$tool-$ext" "APP.$ext")" "$tmp_dir/data-map")
    expected=$(expected_context "${skills[@]}")
    assert_context "$tool .$ext map" "$output" "$expected"
  done
done

output=$(run_event "$(event Edit map-svelte-test tests/App.svelte)" "$tmp_dir/data-extras")
assert_context "Svelte test paths add e2e-testing last" "$output" \
  "$(expected_context frontend-patterns web-patterns e2e-testing)"
output=$(run_event "$(event Edit map-pyi-test tests/types.pyi)" "$tmp_dir/data-extras")
assert_context ".pyi under tests adds python-testing" "$output" \
  "$(expected_context python-patterns python-testing)"
output=$(run_event "$(event Edit map-pyi-control contest/types.pyi)" "$tmp_dir/data-extras")
assert_context "contest is not a test directory" "$output" \
  "$(expected_context python-patterns)"
output=$(run_event "$(event Edit map-rs-win 'tests\test_x.rs')" "$tmp_dir/data-extras")
assert_context "backslash test paths add rust-testing" "$output" \
  "$(expected_context rust-patterns rust-testing)"
output=$(run_event "$(event Edit map-py-name test_user.py)" "$tmp_dir/data-extras")
assert_context "test_*.py filename adds python-testing" "$output" \
  "$(expected_context python-patterns python-testing)"
output=$(run_event "$(event Edit map-py-tail user_test.py)" "$tmp_dir/data-extras")
assert_context "*_test.py filename adds python-testing" "$output" \
  "$(expected_context python-patterns python-testing)"
output=$(run_event "$(event Edit map-rs-tail user_test.rs)" "$tmp_dir/data-extras")
assert_context "*_test.rs filename adds rust-testing" "$output" \
  "$(expected_context rust-patterns rust-testing)"
output=$(run_event "$(event Edit map-uppercase APP.PY)" "$tmp_dir/data-extras")
assert_context "extension matching is case-insensitive" "$output" \
  "$(expected_context python-patterns)"

for ext in py pyi rs sh bash svelte css html vue; do
  output=$(STRUNK_NO_DELIVERY=1 CLAUDE_PLUGIN_DATA="$tmp_dir/data-optout" \
    TMPDIR="$tmp_dir" bash -c "$hook_command" <<<"$(event Edit "off-$ext" "x.$ext")")
  check "delivery opt-out suppresses .$ext" [ -z "$output" ]
done
output=$(STRUNK_NO_DOCTRINE=1 run_event "$(event Edit independent-optout x.py)" "$tmp_dir/data-independent")
assert_context "doctrine opt-out does not disable delivery" "$output" "$(expected_context python-patterns)"
doctrine_command=$(jq -er --arg root "$repo_root" \
  '.hooks.SessionStart[0].hooks[0].command | sub("[$][{]CLAUDE_PLUGIN_ROOT[}]"; $root)' \
  "$repo_root/hooks/hooks.json")
doctrine_output=$(STRUNK_NO_DELIVERY=1 bash -c "$doctrine_command")
check "delivery opt-out does not disable the doctrine hook" \
  [ "$doctrine_output" = "$(cat "$repo_root/hooks/doctrine.txt")" ]

# State separates skills and agent identities and remains valid after midnight.
output=$(run_event "$(event Edit once app.py)" "$tmp_dir/data-once")
assert_context "first Python edit delivers python-patterns" "$output" "$(expected_context python-patterns)"
for path in app.py other.py; do
  output=$(run_event "$(event Edit once "$path")" "$tmp_dir/data-once")
  check "repeated Python edit is empty" [ -z "$output" ]
done
output=$(run_event "$(event Write once test_app.py)" "$tmp_dir/data-once")
assert_context "a later test file delivers only python-testing" "$output" "$(expected_context python-testing)"
for agent in child-a child-b; do
  output=$(run_event "$(event Edit shared-session app.py "$agent")" "$tmp_dir/data-agents")
  assert_context "$agent gets its own first delivery" "$output" "$(expected_context python-patterns)"
  output=$(run_event "$(event Edit shared-session app.py "$agent")" "$tmp_dir/data-agents")
  check "$agent does not get a duplicate" [ -z "$output" ]
done
output=$(run_event "$(event Edit parent-fresh app.py)" "$tmp_dir/data-agents")
assert_context "parent has separate delivery state" "$output" "$(expected_context python-patterns)"

# Simultaneous first calls serialize on one per-agent lock.
mkdir -p "$tmp_dir/concurrent"
for index in $(seq 1 16); do
  run_event "$(event Edit concurrent-session app.py)" "$tmp_dir/data-concurrent" \
    >"$tmp_dir/concurrent/$index" &
done
wait
nonempty=0
for output_file in "$tmp_dir"/concurrent/*; do
  [ -s "$output_file" ] && nonempty=$((nonempty + 1))
done
check "concurrent first calls deliver exactly once" [ "$nonempty" -eq 1 ]

# Invalid events fail open, both with selected storage and with the temp fallback.
for payload in 'not json' '{}' '{"tool_name":"Read","tool_input":{"file_path":"x.py"}}' \
  '{"tool_name":"Edit","session_id":"bad","tool_input":{}}' \
  '{"tool_name":"Read","session_id":"bad","tool_input":{"file_path":4}}' \
  '{"tool_name":"Read","session_id":"bad","agent_id":4,"tool_input":{"file_path":"x.py"}}' \
  '{"tool_name":"Bash","session_id":"bad","tool_input":{"file_path":"x.py"}}' \
  '{"tool_name":"Read","session_id":"bad","tool_input":{"file_path":"notes.md"}}' \
  '{"tool_name":"Read","session_id":"bad","tool_input":{"file_path":"app.ts"}}'; do
  output=$(run_event "$payload" "$tmp_dir/data-invalid")
  check "malformed or unmapped event fails open with CLAUDE_PLUGIN_DATA" [ -z "$output" ]
  output=$(env -u CLAUDE_PLUGIN_DATA TMPDIR="$tmp_dir" bash -c "$hook_command" <<<"$payload")
  check "malformed or unmapped event fails open with temp storage" [ -z "$output" ]
done

# A selected state path that cannot be a directory must not consume delivery.
printf 'file' >"$tmp_dir/not-a-directory"
output=$(run_event "$(event Edit retry-state app.py)" "$tmp_dir/not-a-directory")
check "state failure prints nothing" [ -z "$output" ]
output=$(run_event "$(event Edit retry-state app.py)" "$tmp_dir/data-retry")
assert_context "delivery retries after state failure" "$output" "$(expected_context python-patterns)"

# Missing one body in a multi-skill match prints nothing and saves no state.
fixture="$tmp_dir/plugin"
mkdir -p "$fixture/hooks"
cp "$repo_root/hooks/deliver_rulings.py" "$fixture/hooks/"
cp -R "$repo_root/skills" "$fixture/skills"
rm "$fixture/skills/web-patterns/SKILL.md"
fixture_command="python3 -I \"$fixture/hooks/deliver_rulings.py\""
payload="$(event Edit retry-skills App.svelte)"
output=$(CLAUDE_PLUGIN_DATA="$tmp_dir/data-retry-skills" TMPDIR="$tmp_dir" \
  bash -c "$fixture_command" <<<"$payload")
check "a missing mapped skill prints nothing" [ -z "$output" ]
cp "$repo_root/skills/web-patterns/SKILL.md" "$fixture/skills/web-patterns/"
output=$(CLAUDE_PLUGIN_DATA="$tmp_dir/data-retry-skills" TMPDIR="$tmp_dir" \
  bash -c "$fixture_command" <<<"$payload")
assert_context "delivery retries every skill after repair" "$output" \
  "$(expected_context frontend-patterns web-patterns)"

# Every map entry must name a shipped skill; removing one makes this check fail.
check_map() {
  python3 -I - "$1/hooks/deliver_rulings.py" <<'PY'
import importlib.util
import pathlib
import sys

script = pathlib.Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("delivery", script)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
names = {name for skills in module.SKILLS_BY_EXT.values() for name in skills}
names.update(name for skills in module.TEST_EXTRAS_BY_EXT.values() for name in skills)
missing = sorted(name for name in names if not (script.parent.parent / "skills" / name / "SKILL.md").is_file())
if missing:
    print("missing mapped skills: " + ", ".join(missing), file=sys.stderr)
    raise SystemExit(1)
PY
}
if check_map "$repo_root"; then
  pass=$((pass + 1))
else
  fail=$((fail + 1))
  echo "FAIL: every map entry names a shipped skill" >&2
fi
rm "$fixture/skills/web-patterns/SKILL.md"
if check_map "$fixture" 2>/dev/null; then
  fail=$((fail + 1))
  echo "FAIL: map validation rejects a missing skill" >&2
else
  pass=$((pass + 1))
fi

echo "delivery.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
