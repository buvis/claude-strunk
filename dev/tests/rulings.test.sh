#!/usr/bin/env bash
# Regression tests binding two pytest facts to skills/python-testing/SKILL.md's
# async and --strict-markers rulings (PRD 00016). Needs uv.
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
skill="$repo_root/skills/python-testing/SKILL.md"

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
rg_absent() { ! rg -F -q -- "$1" "$2"; }

run_pytest() {
  uv run --no-project --with pytest --with pytest-asyncio pytest --no-header "$@"
}

# --- case 1: an unmarked async def is not run under strict mode -------------
async_dir="$tmp_dir/async"
mkdir -p "$async_dir"
cat >"$async_dir/test_unmarked.py" <<'EOF'
async def test_unmarked():
    assert False
EOF

unmarked_out=$(cd "$async_dir" && run_pytest test_unmarked.py 2>&1) || true
check "an unmarked async test is collected" contains "$unmarked_out" "collected 1 item"
check "an unmarked async test does not pass" lacks "$unmarked_out" "1 passed"
check "strict mode does not run the coroutine" contains "$unmarked_out" "async def functions are not natively supported"

# --- case 2: asyncio_mode=auto makes the same test run and fail -------------
auto_out=$(cd "$async_dir" && run_pytest -o asyncio_mode=auto test_unmarked.py 2>&1) || true
check "asyncio_mode=auto runs the test (1 failed)" contains "$auto_out" "1 failed"
check "asyncio_mode=auto surfaces the assertion error" contains "$auto_out" "assert False"

# --- case 3: a mistyped marker warns without --strict-markers, fails with ---
marker_dir="$tmp_dir/marker"
mkdir -p "$marker_dir"
cat >"$marker_dir/test_marker.py" <<'EOF'
import pytest


@pytest.mark.slowx
def test_marker():
    assert True
EOF

marker_exit=0
marker_out=$(cd "$marker_dir" && run_pytest test_marker.py 2>&1) || marker_exit=$?
check "an unregistered marker exits 0 without --strict-markers" [ "$marker_exit" -eq 0 ]
check "an unregistered marker warns PytestUnknownMarkWarning" contains "$marker_out" "PytestUnknownMarkWarning"

strict_exit=0
strict_out=$(cd "$marker_dir" && run_pytest --strict-markers test_marker.py 2>&1) || strict_exit=$?
check "--strict-markers turns the unregistered marker into a failure" [ "$strict_exit" -ne 0 ]
check "--strict-markers names the unregistered marker" contains "$strict_out" "slowx"

# --- text checks: the skill states the corrected ruling, not the old one ----
skill_text=$(cat "$skill")
check "the skill states the corrected async ruling" contains "$skill_text" "does not run. pytest 8.4+ fails it"
check "the skill names the unknown-mark warning" contains "$skill_text" "PytestUnknownMarkWarning"
check "the skill no longer states the wrong async ruling" lacks "$skill_text" "silently not collected"

# --- text checks: PRD 00017 web ruling corrections ---------------------------
web_security="$repo_root/skills/web-security/SKILL.md"
web_patterns="$repo_root/skills/web-patterns/SKILL.md"

check "web-security states frame-ancestors 'none'" rg -F -q "frame-ancestors 'none'" "$web_security"
check "web-security states form-action 'self'" rg -F -q "form-action 'self'" "$web_security"
check "web-security states SameSite=Lax" rg -F -q "SameSite=Lax" "$web_security"
check "web-security marks HSTS preload as a deliberate decision" rg -F -q "only as a deliberate decision" "$web_security"
check "web-security does not ship includeSubDomains; preload by default" rg_absent "includeSubDomains; preload" "$web_security"
check "web-patterns defers to frontend-patterns for Svelte" rg -F -q "for Svelte it wins where the two differ" "$web_patterns"

echo "rulings.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
