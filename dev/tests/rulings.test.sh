#!/usr/bin/env bash
# Regression tests for skill rulings. Needs uv, rg and python3.
set -euo pipefail

repo_root="$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)"
skill="$repo_root/skills/python-testing/SKILL.md"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

pass=0
fail=0
skip=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

skip_test() {
  skip=$((skip + 1))
  echo "skipped: $1"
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

check_ruling() {
  local file="$1" line block=$'\n' visible
  local message="ruling text changed: update the probe or the ruling"
  shift
  for line in "$@"; do
    check "$file: $message: $line" rg -F -x -q -- "$line" "$file"
    block+="$line"$'\n'
  done
  # Keep a boundary where a comment hides lines, even for a single ruling.
  visible=$(awk '/<!--/ { hidden=1 } { print hidden ? "<!-- -->" : $0 } /-->/ { hidden=0 }' "$file") || visible=''
  check "$file: $message: block starting with $1" contains $'\n'"$visible"$'\n' "$block"
}

run_python_probes() (
  cd "$tmp_dir" || exit 1
  unset PYTEST_ADDOPTS PYTEST_PLUGINS
  uv run --no-project --with pytest --with pytest-asyncio --with pytest-cov \
    --with ruff --with python-dotenv --with bandit python -I "$repo_root/dev/tests/ruling_probes.py"
)
check "Python ruling probes" run_python_probes

# --- text checks: the skill states the corrected ruling, not the old one ----
skill_text=$(cat "$skill")
check "the skill states the corrected async ruling" contains "$skill_text" "does not run. pytest 8.4+ fails it"
check_ruling "$skill" \
  $'- Patch where the name is *used*, not where it\'s defined: `@patch("myapp.service.requests")`, not `@patch("requests")`.' \
  $'- `autospec=True` so the mock rejects calls the real API would reject.'
check_ruling "$skill" \
  $'- Async: assert with `assert_awaited_once()`, not `assert_called_once()`.'
check_ruling "$skill" \
  $'- `yield` for teardown; the line after `yield` is the cleanup.' \
  $'- Default to function scope. Widen to `module`/`session` only for genuinely expensive resources.' \
  $'- `autouse` hides dependencies — use sparingly; prefer explicit injection.' \
  $'- `tmp_path` for temp files (auto-cleanup, `Path` API), not `tempfile`.'
check_ruling "$skill" \
  $'- `@pytest.mark.parametrize` over loops — distinct test IDs, filterable with `-k`.' \
  $'- Pass `ids=[...]` when params are objects or tuples; pytest already auto-names plain str/int/bool readably.'
check_ruling "$skill" \
  $'- One config in `pyproject.toml` (`[tool.pytest.ini_options]`), not a separate `pytest.ini`.' \
  $'- `--strict-markers` so a typo\'d marker fails instead of passing with only a `PytestUnknownMarkWarning`.' \
  $'- Register custom markers — e.g. `slow`, `@pytest.mark.unit`, `@pytest.mark.integration` — so `--strict-markers` catches a typo.' \
  $'- Coverage locally: `pytest --cov=src --cov-report=term-missing` — the missing-line report is the point; a bare percentage is not actionable.'
check_ruling "$skill" \
  $'- Default mode is `strict`: an async test with no `@pytest.mark.asyncio` does not run. pytest 8.4+ fails it ("async def functions are not natively supported"); older pytest skips it with a warning. Set `asyncio_mode = "auto"` in `[tool.pytest.ini_options]` to drop the per-test marker.' \
  $'- Use `@pytest_asyncio.fixture` for async fixtures in strict mode.'
check "the skill no longer states the wrong async ruling" lacks "$skill_text" "silently not collected"
check "$skill: the historical pytest ruling requires a facts checked date" \
  rg -x -q -- '<!-- facts checked: [0-9]{4}-[0-9]{2}-[0-9]{2} -->' "$skill"

# --- text checks: PRD 00017 web ruling corrections ---------------------------
web_security="$repo_root/skills/web-security/SKILL.md"
web_patterns="$repo_root/skills/web-patterns/SKILL.md"

check "web-security states frame-ancestors 'none'" rg -F -q "frame-ancestors 'none'" "$web_security"
check "web-security states form-action 'self'" rg -F -q "form-action 'self'" "$web_security"
check "web-security states SameSite=Lax" rg -F -q "SameSite=Lax" "$web_security"
check "web-security marks HSTS preload as a deliberate decision" rg -F -q "only as a deliberate decision" "$web_security"
check "web-security does not ship includeSubDomains; preload by default" rg_absent "includeSubDomains; preload" "$web_security"
check "web-patterns defers to frontend-patterns for Svelte" rg -F -q "for Svelte it wins where the two differ" "$web_patterns"

# --- shell-patterns facts (PRD 00023, whose ruling numbers these are) --------
# Test the EXIT advice on both the PATH bash and /bin/bash.
shell_skill="$repo_root/skills/shell-patterns/SKILL.md"
shell_dir="$tmp_dir/shell"
mkdir -p "$shell_dir/sub" "$shell_dir/other/sub"
cd "$shell_dir"
printf 'one\n' >f

# ruling 1: where `set -e` does not stop the script
check "set -e is off in a function that an if tests" \
  [ "$(bash -c 'set -e; f() { false; echo on; }; if f; then :; fi')" = "on" ]
check "set -e stops a function that is called plainly" \
  [ -z "$(bash -c 'set -e; f() { false; echo on; return 1; }; f')" ]
for call in 'while f; do :; done' 'f && :' 'f || :' '! f'; do
  check "set -e is off in the function that this calls: $call" \
    [ "$(bash -c "set -e; f() { false; echo on; return 1; }; $call")" = "on" ]
done
check "set -e is off inside a command substitution by default" \
  [ "$(bash -c 'set -e; x=$(false; printf ok); echo "$x"')" = "ok" ]

# ruling 2: a parent that ignores SIGPIPE passes that on, and the writer then
# does not die. Python restores the default for its child.
run_with_sigpipe() {
  python3 -I -c 'import subprocess, sys
sys.exit(subprocess.run(["bash", "-c", *sys.argv[1:]], timeout=30).returncode)' "$@"
}

status=0
run_with_sigpipe 'set -o pipefail; seq 1 100000 | head -n 1 >/dev/null' || status=$?
check "under pipefail a pipe into head exits 141" [ "$status" -eq 141 ]
status=0
run_with_sigpipe 'set -o pipefail; seq 1 100000 | grep -q 1' || status=$?
check "under pipefail a pipe into grep -q exits 141" [ "$status" -eq 141 ]
status=0
run_with_sigpipe 'set -o pipefail; seq 1 100000 | sed -n 1p >/dev/null' || status=$?
check "under pipefail a pipe into sed -n 1p exits 0" [ "$status" -eq 0 ]
status=0
bash -c 'read -r l < <(true)' || status=$?
check "read from a command with no output returns non-zero" [ "$status" -ne 0 ]
status=0
bash -c 'set -e; IFS= read -r l < <(echo one; exit 3)' || status=$?
check "read hides the failure of the command it reads from" [ "$status" -eq 0 ]
check "sed -n 1p keeps the failure of the command it reads from" \
  [ "$(bash -c 'set -o pipefail; l=$( (echo one; exit 3) | sed -n 1p); echo $?')" = 3 ]
check "read alone returns 1 on a last line with no newline" \
  [ "$(bash -c 'IFS= read -r l < <(printf one); echo $?')" = 1 ]
remedy=$'IFS= read -r line < <("$@") || [ -n "$line" ]; echo "$?:$line"'
check "the read remedy takes only the first line" \
  [ "$(bash -c "$remedy" _ printf '%s\n' 'two words' next)" = "0:two words" ]
check "the read remedy takes a last line with no newline" [ "$(bash -c "$remedy" _ printf one)" = 0:one ]
status=0
endless_out=$(run_with_sigpipe "$remedy" _ yes) || status=$?
check "the read remedy stops on endless output" [ "$status:$endless_out" = 0:0:y ]
check "the read remedy returns 1 on empty output" [ "$(bash -c "$remedy" _ true)" = 1: ]

# ruling 3: grep exits 1 on no match and 2 on a read error
check "grep -c exits 1 on no match" [ "$(bash -c 'grep -c zz f >/dev/null; echo $?')" = 1 ]
check "grep -q exits 1 on no match" [ "$(bash -c 'grep -q zz f; echo $?')" = 1 ]
check "grep -q exits 2 on a missing file" \
  [ "$(bash -c 'grep -q zz missing 2>/dev/null; echo $?')" = 2 ]
check "the grep -c remedy continues with count 0 on no match" \
  [ "$(bash -c 'set -e; count=$(grep -c zz f) || [ $? -eq 1 ]; printf "%s\n" "$count"')" = 0 ]
status=0
bash -c 'set -e; count=$(grep -c zz missing 2>/dev/null) || [ $? -eq 1 ]; exit 0' || status=$?
check "the grep -c remedy stops on a missing file" [ "$status" -ne 0 ]

cat >grep-status.sh <<'EOF'
set -e
rc=0; grep -q "$1" "$2" || rc=$?; [ "$rc" -le 1 ] || exit "$rc"
printf '%s\n' "$rc"
EOF
check "the grep -q remedy leaves rc 0 on a match" [ "$(bash grep-status.sh one f)" = 0 ]
check "the grep -q remedy leaves rc 1 on no match" [ "$(bash grep-status.sh zz f)" = 1 ]
status=0
bash grep-status.sh one missing 2>/dev/null || status=$?
check "the grep -q remedy exits 2 on a missing file" [ "$status" -eq 2 ]

# ruling 4: `local` replaces the status of the assignment
check "local v=\$(false) leaves status 0" \
  [ "$(bash -c 'f() { local v=$(false); echo $?; }; f')" = 0 ]
check "local v; v=\$(false) leaves status 1" \
  [ "$(bash -c 'f() { local v; v=$(false); echo $?; }; f')" = 1 ]

# ruling 5: the trap removes the temporary directory
cat >make-tmp.sh <<'EOF'
set -euo pipefail
tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT
[ -d "$tmp_dir" ]
printf '%s\n' "$tmp_dir"
EOF
made_dir=$(bash make-tmp.sh)
check "the script makes a temporary directory" [ -n "$made_dir" ]
check "the EXIT trap removes the temporary directory" [ ! -e "$made_dir" ]

# The trap only prints: without the unset it sees the caller's local_dir, and
# that value must never reach a delete.
cat >trap-local.sh <<'EOF'
set -euo pipefail
unset local_dir
set_trap() {
  local local_dir=inside
  printf '%s\n' "${local_dir-}" >inside-value
  trap 'printf "%s\n" "$local_dir"' EXIT
}
set_trap
EOF
status=0
trap_out=$(local_dir=inherited bash trap-local.sh 2>trap-error) || status=$?
check "the function sees its local value" [ "$(<inside-value)" = inside ]
check "an EXIT trap that names a function's local fails under set -u once the function returns" [ "$status" -ne 0 ]
check "that trap finds the local unbound" contains "$(<trap-error)" "local_dir: unbound variable"
check "the fixture unsets an inherited local_dir before its trap runs" [ -z "$trap_out" ]

# Run fixed examples only. Compare them with the skill without executing Markdown.
cat >finished.sh <<'EOF'
set -euo pipefail
finished=''
trap 'rc=$?; [ -n "$finished" ] || [ "$rc" -ne 0 ] || rc=1; exit "$rc"' EXIT
case "$1" in
  normal) : ;;
  zero) finished=1; exit 0 ;;
  computed-zero|computed-three|computed-unset)
    case "$1" in
      computed-zero) status=$((2 - 2)) ;;
      computed-three) status=$((5 - 2)) ;;
      computed-unset) unset status ;;
    esac
    rc=$status; finished=1; exit "$rc"
    ;;
  error) exit 3 ;;
  negation) ! true ;;
  and-list) false && true ;;
  unbound) unset nope; echo "$nope" ;;
esac
rc=$?; finished=1; exit "$rc"
EOF

# Add print-only cleanup after saving the status, only for a directory we made.
cat >owned.sh <<'EOF'
set -euo pipefail
finished=''
cleanup_status=$2
cleanup() {
  printf '%s\n' "${tmp_dir-}"
  return "$cleanup_status"
}
tmp_dir=$(mktemp -d "$1")
trap 'rc=$?; cleanup || [ "$rc" -ne 0 ] || rc=1; [ -n "$finished" ] || [ "$rc" -ne 0 ] || rc=1; exit "$rc"' EXIT
printf '%s\n' "$tmp_dir" >owned-path
if [ "$3" = unfinished ]; then exit 0; fi
finished=1; exit "$3"
EOF
status_trap=$(rg '^trap ' finished.sh) || fail_test "finished.sh gives a status-only trap"
trap_prefix="trap 'rc=\$?; "
cleanup_clause="cleanup || [ \"\$rc\" -ne 0 ] || rc=1"
check "the combined trap inserts cleanup immediately after saving status" \
  [ "$(rg '^trap ' owned.sh)" = "$trap_prefix$cleanup_clause; ${status_trap#"$trap_prefix"}" ]
inherited="$shell_dir/caller storage"
mkdir "$inherited"
printf 'keep\n' >"$inherited/sentinel"

check_exit() {
  local status=0
  tmp_dir="$inherited" nope=exported status=9 finished=1 "$1" finished.sh "$2" >trap-output 2>trap-error || status=$?
  if [[ "$2" = unbound || "$2" = computed-unset ]]; then
    check "$1 rejects the unbound variable for $2" [ "$status" -ne 0 ]
    check "$1 reports the unbound variable for $2" contains "$(<trap-error)" ": $3: unbound variable"
  else
    check "$1 exits $3 for $2" [ "$status" -eq "$3" ]
  fi
  check "$1 leaves inherited storage alone for $2" [ ! -s trap-output ]
}

check_owned() {
  local status=0
  tmp_dir="$inherited" finished=1 "$1" owned.sh "$PWD/owned.XXXXXX" "$2" "$3" >trap-output || status=$?
  check "$1 exits $4 for script status $3 and cleanup status $2" [ "$status" -eq "$4" ]
  check "$1 creates its own directory" [ -d "$(<owned-path)" ]
  check "$1 excludes inherited storage from cleanup" [ "$(<owned-path)" != "$inherited" ]
  check "$1 calls cleanup once for its own directory" cmp -s owned-path trap-output
}

for shell in bash /bin/bash; do
  check_exit "$shell" normal 0
  check_exit "$shell" zero 0
  check_exit "$shell" computed-zero 0
  check_exit "$shell" computed-three 3
  check_exit "$shell" computed-unset status
  check_exit "$shell" error 3
  check_exit "$shell" negation 1
  check_exit "$shell" and-list 1
  check_exit "$shell" unbound nope

  check "$shell replaces an earlier EXIT trap" \
    [ "$("$shell" -c 'trap "echo first" EXIT; trap "echo second" EXIT')" = second ]
  # cleanup status, script status, expected exit
  check_owned "$shell" 0 3 3
  check_owned "$shell" 7 3 3
  check_owned "$shell" 0 0 0
  check_owned "$shell" 7 0 1
  check_owned "$shell" 0 unfinished 1

  status=0
  tmp_dir="$inherited" finished=1 "$shell" owned.sh "$PWD/missing/owned.XXXXXX" 0 0 >trap-output 2>trap-error || status=$?
  check "$shell stops when mktemp fails" [ "$status" -ne 0 ]
  check "$shell reports mktemp failure" contains "$(<trap-error)" "mktemp:"
  # A failed assignment can clear tmp_dir. Even a blank line means cleanup ran.
  check "$shell skips cleanup when mktemp fails" [ ! -s trap-output ]
  check "$shell preserves the caller's sentinel" [ "$(<"$inherited/sentinel")" = keep ]
done

# ruling 6: an inherited CDPATH sends a relative cd elsewhere
check "an inherited CDPATH captures a relative cd" contains \
  "$(CDPATH="$shell_dir/other" bash -c 'cd sub >/dev/null && pwd')" "/other/sub"
check "CDPATH='' before cd keeps it relative to the working directory" contains \
  "$(CDPATH="$shell_dir/other" bash -c "CDPATH='' cd sub >/dev/null && pwd")" "/shell/sub"
cat >"sub/my script.sh" <<'EOF'
CDPATH='' cd -- "$(dirname -- "${0}")"
pwd
EOF
check "the script-directory cd works for a script name with a space" contains \
  "$(CDPATH="$shell_dir/other" bash "sub/my script.sh")" "/shell/sub"

# ruling 7: the order of sort depends on the locale
check "LC_ALL=C sort puts B before a" [ "$(printf 'a\nB\n' | LC_ALL=C sort)" = $'B\na' ]
locales=$(locale -a 2>/dev/null) || true
utf8_locale=""
for name in en_US.utf8 en_US.UTF-8; do
  if [[ $'\n'"$locales"$'\n' == *$'\n'"$name"$'\n'* ]]; then utf8_locale="$name"; fi
done
if [ -n "$utf8_locale" ]; then
  check "sort under $utf8_locale puts a before B" \
    [ "$(printf 'a\nB\n' | LC_ALL="$utf8_locale" sort)" = $'a\nB' ]
else
  skip_test "no en_US UTF-8 locale (ruling 7)"
fi

# rulings 8 and 9: what bash 3.2 does not have
system_bash=$(/bin/bash --version 2>/dev/null) || true
if [[ "$system_bash" == *"version 3.2."* ]]; then
  status=0
  /bin/bash -c 'mapfile x </dev/null' 2>/dev/null || status=$?
  check "bash 3.2 has no mapfile" [ "$status" -ne 0 ]
  status=0
  /bin/bash -c 'declare -A m' 2>/dev/null || status=$?
  check "bash 3.2 has no associative arrays" [ "$status" -ne 0 ]
  status=0
  /bin/bash -c 'v=A; echo "${v,,}"' >/dev/null 2>&1 || status=$?
  check "bash 3.2 has no \${var,,}" [ "$status" -ne 0 ]

  status=0
  /bin/bash -c 'set -u; a=(); printf "%s" "${a[@]}"' 2>/dev/null || status=$?
  check "bash 3.2 under set -u fails on an empty array" [ "$status" -ne 0 ]
  check "the array guard passes no argument for an empty array on bash 3.2" \
    [ "$(/bin/bash -c 'set -u; a=(); set -- ${a[@]+"${a[@]}"}; echo $#')" = 0 ]
  check "the array guard keeps each element of a filled array on bash 3.2" \
    [ "$(/bin/bash -c 'set -u; a=(one "two words"); set -- ${a[@]+"${a[@]}"}; echo $#')" = 2 ]
  # ruling 5 on bash 3.2: with `set -e`, the trap hides a `set -u` failure
  status=0
  nope=exported /bin/bash -c 'set -euo pipefail; unset nope; trap "echo \$?" EXIT; echo "$nope"' >trap-rc 2>trap-error || status=$?
  check "the bash 3.2 control reaches the unbound variable" contains "$(<trap-error)" "nope: unbound variable"
  check "on bash 3.2 under set -eu an unbound variable exits 0 with an EXIT trap, which sees 0" \
    [ "$status:$(<trap-rc)" = 0:0 ]
else
  skip_test "no bash 3.2 (ruling 5 exit trap)"
  skip_test "no bash 3.2 (ruling 8)"
  skip_test "no bash 3.2 (ruling 9)"
fi
check "the array guard keeps each element of a filled array on the PATH bash" \
  [ "$(bash -c 'set -u; a=(one "two words"); set -- ${a[@]+"${a[@]}"}; echo $#')" = 2 ]

# The controls show that the ruling 8 snippets fail for the version alone.
if bash -c '((BASH_VERSINFO[0] >= 4))'; then
  check "bash 4+ has mapfile" bash -c 'mapfile x </dev/null'
  check "bash 4+ has associative arrays" bash -c 'declare -A m'
  check "bash 4+ has \${var,,}" [ "$(bash -c 'v=A; echo "${v,,}"')" = "a" ]
else
  skip_test "no bash 4+ on PATH (ruling 8 controls)"
fi

# ruling 10: echo eats an option and can rewrite a backslash
check "echo prints nothing for the data -n" \
  [ "$(bash -c 'x=-n; echo "$x"; printf end')" = "end" ]
check "echo prints only a newline for the data -e" \
  [ "$(bash -c 'x=-e; echo "$x"; printf end')" = $'\nend' ]
check "printf prints the data -n" [ "$(bash -c 'x=-n; printf "%s\n" "$x"')" = "-n" ]
check "echo under xpg_echo rewrites a backslash" \
  [ "$(bash -c 'shopt -s xpg_echo; echo "a\tb"')" != "$(bash -c 'printf "%s\n" "a\tb"')" ]

# --- text checks: shell-patterns states each ruling --------------------------
check "shell-patterns states where set -e is off" rg -F -q -- "by default inside" "$shell_skill"
check "shell-patterns states the exit 141 trap" rg -F -q -- "kill the writer with exit 141" "$shell_skill"
check "shell-patterns states the grep exit status" rg -F -q -- "exit 1 on no match" "$shell_skill"
check "shell-patterns states that local hides the status" rg -F -q -- "hides the exit status of the command" "$shell_skill"
check "shell-patterns states the temporary directory" rg -F -q -- $'tmp_dir=$(mktemp -d)' "$shell_skill"
check "shell-patterns states the global tmp_dir" rg -F -q -- "can run after a function's locals" "$shell_skill"
check "shell-patterns states the read remedy" rg -F -q -- $'|| [ -n "$line" ]' "$shell_skill"
# A blank line can precede another paragraph in the same bullet.
exit_ruling=$(awk '
  found && /^- / { exit }
  /On bash 3.2 under `set -eu`/ { found = 1 }
  found { print }
' "$shell_skill")
check "shell-patterns gives the status-only trap" contains "$exit_ruling" "\`$status_trap\`"
status=0
rg -qw rm <<<"$exit_ruling" || status=$?
check "shell-patterns keeps deletion out of the status example" [ "$status" -eq 1 ]
# A quoted example can also appear in advice to avoid it. Match the whole ruling.
warning=$'- On bash 3.2 under `set -eu`, an unbound variable can make the script exit 0 and the EXIT trap see `$?` as 0.'
setup="Start with \`finished=''\`, then install \`$status_trap\`."
finish="End with \`$(sed -n '$p' finished.sh)\`."
computed_exit=$(sed -n 's/^    \(rc=.*\)$/\1/p' finished.sh)
early="Mark early exits that can succeed with \`finished=1; exit 0\` or \`$computed_exit\`."
ownership=$'Use one EXIT trap. A second replaces the first. For temporary storage, install the trap only after `mktemp -d` succeeds.'
guard="Inside the trap, insert \`$cleanup_clause\` immediately after \`rc=\$?\`. Use the deletion command from the \`mktemp -d\` rule for \`cleanup\`."
check "shell-patterns preserves exit status and limits cleanup to owned storage" \
  [ "$exit_ruling" = "$warning $setup $finish $early $ownership $guard Never delete an inherited path." ]
check "shell-patterns states the CDPATH guard" rg -F -q -- "CDPATH='' cd --" "$shell_skill"
check "shell-patterns states LC_ALL=C sort" rg -F -q -- "LC_ALL=C sort" "$shell_skill"
check "shell-patterns states that macOS has bash 3.2" rg -F -q -- "macOS ships bash 3.2" "$shell_skill"
check "shell-patterns states the empty array trap" rg -F -q -- $'bash 3.2 under `set -u` fails on the plain form' "$shell_skill"
check "shell-patterns states printf for data" rg -F -q -- "printf '%s\n'" "$shell_skill"

# Claude Code replaces these with the invocation arguments. Exit 1 is "no
# match"; a missing file gives 2 and must fail.
status=0
rg -q -- '\$[0-9]|\$ARGUMENTS' "$shell_skill" || status=$?
check "shell-patterns holds no invocation-argument placeholder" [ "$status" -eq 1 ]

# --- text checks: python-patterns (PRD 00021) --------------------------------
patterns="$repo_root/skills/python-patterns/SKILL.md"
check_ruling "$patterns" \
  $'| `X \\| Y`, not `Union[X, Y]` | Runtime syntax since 3.10; clearer. |' \
  $'| `Protocol`, not `ABC`, for duck typing | Structural typing; no inheritance you don\'t control. |' \
  $'| `@dataclass(frozen=True)` for immutable records, plain `dataclass` only when you must mutate, `NamedTuple` for lightweight immutable rows | Pydantic only when you need validation. |' \
  $'| `raise New(...) from e` | Marks the explicit cause. A bare `raise New()` still chains implicitly ("During handling..."); use `from None` to suppress. |' \
  $'| `@functools.wraps` on every decorator | Without it the wrapper loses `__name__`, `__doc__`, signature. |' \
  $'| `pathlib.Path`, not `os.path` | One object, no string surgery. |'
check_ruling "$patterns" \
  $'**Never name a `.py` file in kebab-case.** `import my-script` is a `SyntaxError`, though `importlib.import_module("my-script")` can load `my-script.py`. Use kebab-case for the `pyproject.toml` distribution name and CLI command, and map both to a `snake_case` module.'
check_ruling "$patterns" \
  $'# Mutable default argument — shared across calls' \
  $'def bad(items=[]): ...' \
  $'def good(items=None):' \
  $'    items = [] if items is None else items' \
  $'' \
  $'# Without an inherited or declared __dict__, __slots__ blocks dynamic attributes.' \
  $'# Use only on fixed, memory-sensitive classes you won\'t extend.' \
  $'' \
  $'# __double_leading is name-mangled to _Class__double_leading.' \
  $'# Surprises you in subclasses, pickling, and monkey-patching.' \
  $'' \
  $'if value is None: ...             # never == None'
check_ruling "$patterns" \
  $'Avoid `from module import *`. Use `isinstance`, never `type(x) ==`.'
check_ruling "$patterns" \
  $'**ruff** to format, sort imports and lint (`ruff format`, `ruff check --extend-select I --fix`). Type annotations on every function signature — no exceptions for "obvious" returns.'
check_ruling "$patterns" \
  $'- Read secrets with `os.environ["API_KEY"]`, never `.get()` — a missing secret must raise `KeyError` at startup, not surface as `None` at request time.' \
  $'- `python-dotenv` loads a local `.env` in development only. Never commit one.' \
  $'- `bandit -r src/` for static security analysis.'
check "$patterns: the historical union ruling requires a facts checked date" \
  rg -x -q -- '<!-- facts checked: [0-9]{4}-[0-9]{2}-[0-9]{2} -->' "$patterns"

# --- text checks: check-python-compat quick reference (PRD 00021) ------------
compat="$repo_root/skills/check-python-compat"
check_compat_row() {
  local file="$1" section="$2" category="$3" row="$4"
  local line h2='' h3='' hidden=0 found=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ "$line" == *'<!--'* ]] && hidden=1
    if ((hidden)); then
      [[ "$line" == *'-->'* ]] && hidden=0
      continue
    fi
    case "$line" in
      '# '*) h2=''; h3='' ;;
      '## '*) h2="$line"; h3='' ;;
      '### '*) h3="$line" ;;
      "$row")
        if [[ "$h2" == "$section" && "$h3" == "$category" ]]; then
          found=1
          break
        fi ;;
    esac
  done <"$file"
  if ((found)); then
    check_ruling "$file" "$row"
  else
    fail_test "$file: $section $category: ruling text changed: update the probe or the ruling: $row"
  fi
}

check_compat_pair() {
  check_compat_row "$compat/SKILL.md" '## Quick reference — most common traps' '' "$3"
  check_compat_row "$compat/references/compat-table.md" "$1" "$2" "$4"
}

added_312='## Added in 3.12 (unavailable on 3.11)'
added_314='## Added in 3.14 (unavailable on 3.11, 3.12, 3.13)'
check_compat_pair "$added_312" '### New syntax' \
  $'| `type X = ...` statement | 3.12+ | `TypeAlias` annotation |' \
  $'| `type X = int` (PEP 695) | `X: TypeAlias = int` |'
check_compat_pair "$added_312" '### New syntax' \
  $'| `f"{x:{"y"}}"` nested quotes | 3.12+ | avoid quote reuse in f-strings |' \
  $'| f-string quote reuse: `f"{",".join(x)}"` | use different quotes (`f"{\',\'.join(x)}"`) or variables |'
check_compat_pair "$added_312" '### Removed modules (existed in 3.11, gone in 3.12)' \
  $'| `distutils` | removed 3.12 | `setuptools` |' \
  $'| `distutils` | `setuptools` |'
check_compat_pair "$added_314" '### New syntax' \
  $'| `except A, B:` (no parens, no `as`) (PEP 758) | 3.14+ | `except (ValueError, TypeError):` |' \
  $'| `except A, B:` (unparenthesized, no `as` clause) (PEP 758) | `except (A, B):` |'
check_compat_pair "$added_314" '### New syntax' \
  $'| `t"..."` template strings (PEP 750) | 3.14+ | use f-strings or explicit string building |' \
  $'| `t"..."` template strings (PEP 750) — `t` prefix returns `string.templatelib.Template` preserving static parts and interpolations separately | No backport; use f-strings or explicit string building |'

echo "rulings.test.sh: $pass passed, $fail failed, $skip skipped"
[ "$fail" -eq 0 ]
