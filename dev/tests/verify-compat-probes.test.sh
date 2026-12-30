#!/usr/bin/env bash
# Regression tests for dev/bin/verify_compat_probes.py (PRD
# 00007-add-compat-verify-script-v1), the per-interpreter compat-table
# probe/assertion manifest invoked as:
#   uv run --python <ver> [--with typing_extensions] \
#     dev/bin/verify_compat_probes.py
# (one case adds `--table`). Exercises a representative subset of the claim ids
# (pep758-except-syntax, typing-typeis, typing-readonly,
# typevar-pep696-default, copy-replace, typing-extensions-typeis-backport,
# typing-extensions-readonly-backport) as real `uv run` invocations against
# whichever of Python 3.11-3.15 `uv` provides on this machine.
#
# Uses parallel indexed arrays (matrix_out[i]/matrix_exit[i], keyed by the
# same index as matrix_versions[i]), not `declare -A`: associative arrays
# need bash 4+, and macOS ships /bin/bash 3.2 (review cycle 1, task 8).
set -euo pipefail

# Same rule as dev/bin/verify-compat: only interpreters that uv manages. A
# system Python can carry setuptools (distutils) or typing_extensions.
export UV_PYTHON_PREFERENCE=only-managed

repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
probes="$repo_root/dev/bin/verify_compat_probes.py"

pass=0
fail=0

fail_test() {
  fail=$((fail + 1))
  echo "FAIL: $1" >&2
}

# Copies the two sibling modules of the probes file into directory "$1", so a
# scratch copy of the probes file loads them from its own directory.
copy_siblings() {
  cp "$repo_root/dev/bin/compat_table.py" "$repo_root/dev/bin/compat_probe_helpers.py" "$1/"
}

# --- build the matrix once: every interpreter is invoked with
#     --with typing_extensions, matching dev/bin/verify-compat's own uniform
#     driver call (all five interpreters, same flags, per design). All of
#     3.11-3.15 are pre-cached on this machine (confirmed via
#     `uv python list --only-installed` during test authoring); on a machine
#     where one is not cached, `uv run --python <ver>` downloads it on first
#     use, which is expected to take minutes and is not a test failure.
te_pin=$(grep -o 'typing_extensions==[0-9.]*' "$repo_root/dev/bin/verify-compat")
matrix_versions=(3.11 3.12 3.13 3.14 3.15)
matrix_out=()
matrix_exit=()

matrix_index_of() {
  local v="$1" i
  for i in "${!matrix_versions[@]}"; do
    if [ "${matrix_versions[$i]}" = "$v" ]; then
      printf '%s' "$i"
      return 0
    fi
  done
  return 1
}

for v in "${matrix_versions[@]}"; do
  ec=0
  out=$(uv run --python "$v" --no-project --with "$te_pin" "$probes" 2>&1) || ec=$?
  matrix_out+=("$out")
  matrix_exit+=("$ec")
done

# --- 1. parses and runs on the oldest supported interpreter, 3.11 ----------
# Version-gated syntax (PEP 758 etc.) must live behind compile()/exec() of
# strings, never literal code, so the file itself must parse on 3.11 even
# though several probes target syntax/APIs added in 3.12-3.15.
py311_idx=$(matrix_index_of 3.11)
py311_exit="${matrix_exit[$py311_idx]}"
py311_out="${matrix_out[$py311_idx]}"
if { [ "$py311_exit" -eq 0 ] || [ "$py311_exit" -eq 1 ]; } \
  && [[ "$py311_out" != *"Traceback (most recent call last)"* ]]; then
  pass=$((pass + 1))
else
  fail_test "running under py3.11 exits 0 or 1 with no unhandled traceback (got exit $py311_exit)"
  printf '%s\n' "$py311_out" >&2
fi

# --- 2. a correct implementation is green (exit 0, no FAIL lines) on an ----
#        interpreter below the 3.13 typing-additions boundary (3.12) -------
# This deliberately does NOT assert that "typing-typeis: ok" means TypeIs
# is present - on 3.12 that line means the absence-check passed - so the
# only claim this test makes is the documented overall contract: a correct
# implementation is green on every interpreter, including below the 3.13
# boundary.
py312_idx=$(matrix_index_of 3.12)
py312_exit="${matrix_exit[$py312_idx]}"
py312_out="${matrix_out[$py312_idx]}"
if [ "$py312_exit" -eq 0 ] && [[ "$py312_out" != *"FAIL "* ]]; then
  pass=$((pass + 1))
else
  fail_test "py3.12 run is clean against the current compat-table claims (exit $py312_exit)"
  printf '%s\n' "$py312_out" >&2
fi

# --- 3. the typing_extensions backport probes actually require the flag ---
py313_idx=$(matrix_index_of 3.13)
py314_idx=$(matrix_index_of 3.14)
if [[ "${matrix_out[$py311_idx]}" == *"typing-extensions-typeis-backport: ok"* ]]; then
  pass=$((pass + 1))
else
  fail_test "typing-extensions-typeis-backport succeeds on py3.11 with --with typing_extensions"
  printf '%s\n' "${matrix_out[$py311_idx]}" >&2
fi

if [[ "${matrix_out[$py311_idx]}" == *"typing-extensions-readonly-backport: ok"* ]]; then
  pass=$((pass + 1))
else
  fail_test "typing-extensions-readonly-backport succeeds on py3.11 with --with typing_extensions"
  printf '%s\n' "${matrix_out[$py311_idx]}" >&2
fi

if [[ "${matrix_out[$py313_idx]}" == *"typing-extensions-typeis-backport: ok"* ]]; then
  pass=$((pass + 1))
else
  fail_test "typing-extensions-typeis-backport also succeeds on py3.13 (boundary is the 3.11 floor, not special-cased to pre-3.13 interpreters only)"
  printf '%s\n' "${matrix_out[$py313_idx]}" >&2
fi

# typing_extensions is confirmed NOT resolvable on py3.11 without --with in
# this environment (verified during authoring: `uv run --python 3.11
# --no-project python -c "import typing_extensions"` raises
# ModuleNotFoundError), so omitting the flag below is a genuine negative,
# not a false-negative risk. The probe must fail or error clearly rather
# than silently reporting itself "ok" when the dependency it exercises is
# actually missing.
te_missing_exit=0
te_missing_out=$(uv run --python 3.11 --no-project "$probes" 2>&1) || te_missing_exit=$?
if [ "$te_missing_exit" -ne 0 ] \
  && [[ "$te_missing_out" != *"typing-extensions-typeis-backport: ok"* ]]; then
  pass=$((pass + 1))
else
  fail_test "omitting --with typing_extensions on py3.11 fails/errors rather than silently reporting the backport probe ok (exit $te_missing_exit)"
  printf '%s\n' "$te_missing_out" >&2
fi

# A probe that raises (here an ImportError, not an AssertionError) becomes a
# FAIL line for its own claim, and the run goes on to the claims after it.
if [[ "$te_missing_out" == *"FAIL typing-extensions-typeis-backport (py3.11):"* ]] \
  && [[ "$te_missing_out" == *"removed-pep594-aifc: ok"* ]] \
  && [[ "$te_missing_out" != *"Traceback (most recent call last)"* ]]; then
  pass=$((pass + 1))
else
  fail_test "a probe that raises prints a FAIL line for its claim, with no traceback, and later claims still run"
  printf '%s\n' "$te_missing_out" >&2
fi

# --- 4. full run across every tested interpreter exits 0 cleanly -----------
matrix_all_green=1
for i in "${!matrix_versions[@]}"; do
  if [ "${matrix_exit[$i]}" -ne 0 ]; then
    matrix_all_green=0
  fi
done
if [ "$matrix_all_green" -eq 1 ]; then
  pass=$((pass + 1))
else
  fail_test "full run across all tested interpreters (${matrix_versions[*]}) exits 0 cleanly"
  for i in "${!matrix_versions[@]}"; do
    if [ "${matrix_exit[$i]}" -ne 0 ]; then
      printf 'py%s exit %s:\n%s\n' "${matrix_versions[$i]}" "${matrix_exit[$i]}" "${matrix_out[$i]}" >&2
    fi
  done
fi

# --- 5. the full matrix clears the ">=20 assertions" acceptance floor ------
total_ok=0
for i in "${!matrix_versions[@]}"; do
  ok_count=$(printf '%s\n' "${matrix_out[$i]}" | grep -c ': ok$' || true)
  total_ok=$((total_ok + ok_count))
done
if [ "$total_ok" -ge 20 ]; then
  pass=$((pass + 1))
else
  fail_test "full matrix reports at least 20 ': ok' lines total across tested interpreters (got $total_ok)"
fi

# --- any FAIL line that does appear matches the documented exact shape -----
# "FAIL <claim_id> (py<major>.<minor>): expected <expected>, got <actual>"
# A correct implementation prints none of these across the matrix above;
# this is an invariant check on whatever did get printed, not a claim that
# a FAIL line must exist.
shape_ok=1
shape_regex='^FAIL [a-z0-9-]+ \(py[0-9]+\.[0-9]+\): expected .+, got .+$'
for i in "${!matrix_versions[@]}"; do
  v="${matrix_versions[$i]}"
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    if [[ ! "$line" =~ $shape_regex ]]; then
      shape_ok=0
      fail_test "FAIL line matches the documented shape (py$v: $line)"
    fi
  done < <(printf '%s\n' "${matrix_out[$i]}" | grep '^FAIL ' || true)
done
if [ "$shape_ok" -eq 1 ]; then
  pass=$((pass + 1))
fi

# --- near-miss claim ids each get their own, independently correct outcome -
# "typing-typeis" and "typing-extensions-typeis-backport" share the
# "typeis" substring; a stub that reports one as a proxy for the other
# would still need to get every one of these exactly right here, on py3.13
# where all of them are on their "after" side (stdlib additions present,
# backport always works).
if grep -qxF "typing-typeis: ok" <<<"${matrix_out[$py313_idx]}" \
  && grep -qxF "typing-extensions-typeis-backport: ok" <<<"${matrix_out[$py313_idx]}" \
  && grep -qxF "copy-replace: ok" <<<"${matrix_out[$py313_idx]}" \
  && grep -qxF "typing-readonly: ok" <<<"${matrix_out[$py313_idx]}" \
  && grep -qxF "typevar-pep696-default: ok" <<<"${matrix_out[$py313_idx]}"; then
  pass=$((pass + 1))
else
  fail_test "distinct 3.13-boundary claims (typing-typeis, typing-readonly, typevar-pep696-default, copy-replace) and the always-on backport claim each report their own exact ok line on py3.13"
  printf '%s\n' "${matrix_out[$py313_idx]}" >&2
fi

# --- the same claim is correctly 'ok' on both sides of its version --------
#     boundary, proving the probe is not hardcoded to one direction --------
# pep758-except-syntax: "before" on py3.13 (unparenthesized except must
# still fail to compile) and "after" on py3.14 (must compile).
if grep -qxF "pep758-except-syntax: ok" <<<"${matrix_out[$py313_idx]}" \
  && grep -qxF "pep758-except-syntax: ok" <<<"${matrix_out[$py314_idx]}"; then
  pass=$((pass + 1))
else
  fail_test "pep758-except-syntax reports ok on both the before side (py3.13) and the after side (py3.14), not just one direction"
  printf '%s\n%s\n' "${matrix_out[$py313_idx]}" "${matrix_out[$py314_idx]}" >&2
fi

# --- 6. a falsified claim (task 3's own acceptance criterion) is caught ---
# Copy the probes file to a scratch dir and invert the pep758-except-syntax
# boundary from 3.14 to 3.12, so a py3.13 run (which is >= 3.12, "after"
# side) now expects `except ValueError, TypeError:` to compile - which it
# does not on py3.13, where the syntax is still an error. This proves a
# flipped manifest entry makes the run exit non-zero and print the exact
# FAIL line, not just that a correct manifest happens to pass.
scratch_dir=$(mktemp -d)
scratch_probes="$scratch_dir/verify_compat_probes.py"
cp "$probes" "$scratch_probes"
copy_siblings "$scratch_dir" \
  || fail_test "the scratch_probes copy gets compat_table.py and compat_probe_helpers.py beside it"
python3 - "$scratch_probes" <<'PYEOF'
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    text = f.read()
marker = '"id": "pep758-except-syntax",'
idx = text.index(marker)
old = '"boundary": (3, 14),'
needle_idx = text.index(old, idx)
text = text[:needle_idx] + '"boundary": (3, 12),' + text[needle_idx + len(old):]
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
PYEOF

real_table="$repo_root/skills/check-python-compat/references/compat-table.md"
falsified_exit=0
falsified_out=$(uv run --python 3.13 --no-project --with typing_extensions "$scratch_probes" --table "$real_table" 2>&1) || falsified_exit=$?
rm -rf "$scratch_dir"

if [ "$falsified_exit" -ne 0 ] \
  && [[ "$falsified_out" == *"FAIL pep758-except-syntax (py3.13):"* ]]; then
  pass=$((pass + 1))
else
  fail_test "inverting the pep758-except-syntax boundary to 3.12 makes the py3.13 run exit non-zero with the exact FAIL line"
  printf '%s\n' "$falsified_out" >&2
fi

# --- 7. a green run prints nothing on stderr -------------------------------
# Probes of deprecated names (ast.Bytes, sqlite3.version) warn on 3.12 and
# 3.13; the runner must not pass that noise on.
quiet_err=$(uv run --python 3.12 --no-project --with typing_extensions "$probes" 2>&1 >/dev/null) || true
if [[ "$quiet_err" != *"DeprecationWarning"* ]]; then
  pass=$((pass + 1))
else
  fail_test "a green py3.12 run prints no DeprecationWarning on stderr"
  printf '%s\n' "$quiet_err" >&2
fi

# --- 8. the compat floor expires (end of life of 3.11: 2027-10-31) ---------
# VERIFY_COMPAT_TODAY replaces the system clock. The warning window opens 90
# days before the end date (2027-08-02) and still includes the end date.
warning_regex='^WARNING: the compat floor 3\.11 ends on'
expired_regex='^Error: the compat floor 3\.11 expired on'
table_regex="$expired_regex.*skills/check-python-compat/references/compat-table\\.md"

run_compat_on() {
  date_exit=0
  date_out=$(VERIFY_COMPAT_TODAY="$1" "$repo_root/dev/bin/verify-compat" 2>&1) || date_exit=$?
}

pass_test() {
  pass=$((pass + 1))
  echo "PASS: $1"
}

fail_date_test() {
  fail_test "$1 (exit $date_exit)"
  printf '%s\n' "$date_out" >&2
}

name="a date before the window (2027-08-01) exits 0 with no floor warning or error"
run_compat_on 2027-08-01
if [ "$date_exit" -eq 0 ] \
  && ! grep -q "$warning_regex" <<<"$date_out" \
  && ! grep -q "$expired_regex" <<<"$date_out"; then
  pass_test "$name"
else
  fail_date_test "$name"
fi

# Both edges of the window: its first day and the end date itself.
for day in 2027-08-02 2027-10-31; do
  name="a date inside the window ($day) warns, runs the matrix and exits 0"
  run_compat_on "$day"
  if [ "$date_exit" -eq 0 ] \
    && grep -q "$warning_regex" <<<"$date_out" \
    && ! grep -q "$expired_regex" <<<"$date_out" \
    && grep -q '^verify-compat: .* 0 failures$' <<<"$date_out"; then
    pass_test "$name"
  else
    fail_date_test "$name"
  fi
done

name="a date after the end (2027-11-01) exits non-zero with an error that names the compat table"
run_compat_on 2027-11-01
if [ "$date_exit" -ne 0 ] && grep -q "$table_regex" <<<"$date_out"; then
  pass_test "$name"
else
  fail_date_test "$name"
fi

for day in 2027/11/01 2027-11-1 2027-13-01 tomorrow; do
  name="a malformed VERIFY_COMPAT_TODAY ($day) is rejected by name"
  run_compat_on "$day"
  if [ "$date_exit" -ne 0 ] && grep -qF "VERIFY_COMPAT_TODAY '$day'" <<<"$date_out"; then
    pass_test "$name"
  else
    fail_date_test "$name"
  fi
done

# --- 9. every new claim (PRD 00015) is ok on both ends of the matrix -------
# py3.11 is below every new boundary (3.12 to 3.15) and py3.15 is at or above
# all of them, so each new probe runs on its before and on its after side.
new_ids=(
  pep695-generic-class-syntax fstring-backslash-syntax fstring-nesting-syntax
  fstring-multiline-comment-syntax removed-module-asyncore removed-module-smtpd
  removed-api-ssl-match-hostname removed-api-locale-format
  removed-api-pkgutil-impimporter deprecated-datetime-utcnow
  deprecated-datetime-utcfromtimestamp deprecated-typing-bytestring
  deprecated-calendar-january deprecated-bool-invert deprecated-gen-throw-3arg
  deprecated-tarfile-extract-no-filter tstring-syntax
  pep765-finally-syntax-warning new-module-compression-zstd
  new-module-concurrent-interpreters removed-ast-constant-n
  removed-asyncio-child-watcher removed-pkgutil-get-loader
  removed-configparser-legacyinterpolation removed-locale-resetlocale
  removed-re-template lazy-import-syntax comprehension-unpacking-syntax
  removed-http-server-cgihttprequesthandler removed-platform-java-ver
  removed-pep594-audioop removed-pep594-cgi removed-pep594-cgitb
  removed-pep594-chunk removed-pep594-imghdr removed-pep594-mailcap
  removed-pep594-nntplib removed-pep594-pipes removed-pep594-sndhdr
  removed-pep594-sunau removed-pep594-uu removed-pep594-xdrlib
)
py315_idx=$(matrix_index_of 3.15)
for v_idx in "$py311_idx" "$py315_idx"; do
  missing=""
  for id in "${new_ids[@]}"; do
    grep -qxF "$id: ok" <<<"${matrix_out[$v_idx]}" || missing="$missing $id"
  done
  if [ "${#new_ids[@]}" -eq 42 ] && [ -z "$missing" ]; then
    pass=$((pass + 1))
  else
    fail_test "each of the 42 new claim ids prints its exact ok line on py${matrix_versions[$v_idx]} (missing:${missing:- none})"
    printf '%s\n' "${matrix_out[$v_idx]}" >&2
  fi
done

# Exactly 85 claims (43 old + 42 new) each report ok on every interpreter.
ok_counts=""
all_85=1
for i in "${!matrix_versions[@]}"; do
  ok_count=$(grep -c ': ok$' <<<"${matrix_out[$i]}" || true)
  ok_counts="$ok_counts py${matrix_versions[$i]}=$ok_count"
  [ "$ok_count" -eq 85 ] || all_85=0
done
if [ "$all_85" -eq 1 ]; then
  pass=$((pass + 1))
else
  fail_test "every interpreter prints exactly 85 ': ok' lines (got$ok_counts)"
fi

# --- 10. the tarfile warning probe stops expecting a warning at 3.14 ---------
# 3.12 and 3.13 warn on extract() without a filter; 3.14 made 'data' the
# default and does not warn. Both sides must be ok.
if grep -qxF "deprecated-tarfile-extract-no-filter: ok" <<<"${matrix_out[$py312_idx]}" \
  && grep -qxF "deprecated-tarfile-extract-no-filter: ok" <<<"${matrix_out[$py314_idx]}"; then
  pass=$((pass + 1))
else
  fail_test "deprecated-tarfile-extract-no-filter reports ok on py3.12 (warns) and on py3.14 (no warning)"
  printf '%s\n%s\n' "${matrix_out[$py312_idx]}" "${matrix_out[$py314_idx]}" >&2
fi

# --- 11. falsified new probes are caught (pattern of case 6) ----------------
# Runs a scratch copy of the probes on py"$4", with the boundary of claim "$1"
# moved from (3, "$2") to (3, "$3"). Sets falsified_exit and falsified_out.
# The move must land inside the entry of "$1"; if it cannot, the run is
# reported as a fixture error and the case fails.
run_falsified() {
  local claim="$1" old_minor="$2" new_minor="$3" ver="$4" dir
  dir=$(mktemp -d)
  cp "$probes" "$dir/verify_compat_probes.py"
  falsified_exit=0
  if copy_siblings "$dir" && python3 - "$dir/verify_compat_probes.py" "$claim" "$old_minor" "$new_minor" <<'PYEOF'
import re
import sys

path, claim, old_minor, new_minor = sys.argv[1:]
with open(path, encoding="utf-8") as f:
    text = f.read()
start = re.search(r'"id":\s*"' + re.escape(claim) + '"', text)
if start is None:
    sys.exit(f"no entry {claim}")
end = text.find('"id":', start.end())
end = len(text) if end == -1 else end
pattern = re.compile(r'"boundary":\s*\(\s*3\s*,\s*' + old_minor + r'\s*\)')
found = pattern.search(text, start.end(), end)
if found is None:
    sys.exit(f"no boundary (3, {old_minor}) in {claim}")
new = f'"boundary": (3, {new_minor})'
text = text[:found.start()] + new + text[found.end():]
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
PYEOF
  then
    falsified_out=$(uv run --python "$ver" --no-project --with "$te_pin" \
      "$dir/verify_compat_probes.py" --table "$real_table" 2>&1) || falsified_exit=$?
  else
    falsified_exit=99
    falsified_out="fixture error: could not copy siblings or move the boundary of $claim"
  fi
  rm -rf "$dir"
}

# A falsified run fails for claim "$1" alone: one FAIL line, which starts
# with "$2"; the claim "$3", which shares a prefix or a boundary, stays ok.
assert_falsified() {
  local desc="$1" fail_prefix="$2" neighbour="$3" fail_lines
  fail_lines=$(grep -c '^FAIL ' <<<"$falsified_out" || true)
  if [ "$falsified_exit" -ne 0 ] && [ "$fail_lines" -eq 1 ] \
    && grep -q "^$fail_prefix" <<<"$falsified_out" \
    && grep -qxF "$neighbour: ok" <<<"$falsified_out"; then
    pass=$((pass + 1))
  else
    fail_test "$desc (exit $falsified_exit, $fail_lines FAIL lines)"
    printf '%s\n' "$falsified_out" >&2
  fi
}

# tstring-syntax at 3.13: py3.13 now expects t"..." to compile; it does not.
run_falsified tstring-syntax 14 13 3.13
assert_falsified "moving the tstring-syntax boundary to 3.13 makes the py3.13 run fail with its FAIL line" \
  'FAIL tstring-syntax (py3\.13): ' pep758-except-syntax

# A warning probe: at 3.11, py3.11 expects a DeprecationWarning that 3.11
# does not emit.
run_falsified deprecated-datetime-utcnow 12 11 3.11
assert_falsified "moving the deprecated-datetime-utcnow boundary to 3.11 makes the py3.11 run fail, expecting a warning" \
  'FAIL deprecated-datetime-utcnow (py3\.11): expected a DeprecationWarning from ' \
  deprecated-datetime-utcfromtimestamp

# The SyntaxWarning probe sees the warning inside the matrix: at 3.15, py3.14
# is on the before side and must not warn, but it does.
run_falsified pep765-finally-syntax-warning 14 15 3.14
assert_falsified "moving the pep765-finally-syntax-warning boundary to 3.15 makes the py3.14 run fail" \
  'FAIL pep765-finally-syntax-warning (py3\.14): ' tstring-syntax

# --- 12. probes read the interpreter, not a second copy of the boundary -----
# Fake modules on PYTHONPATH give py3.13 modules it lacks: removed in 3.12
# (asyncore) and 3.13 (aifc, audioop), and added in 3.14 (the compression
# package, which the old claim new-module-compression probes, and
# compression.zstd).
# The manifest is unchanged, so only a probe that looks at the interpreter
# fails; a probe that compares the boundary to a hardcoded copy stays ok.
fake_dir=$(mktemp -d)
mkdir "$fake_dir/compression"
for mod in aifc asyncore audioop compression/__init__ compression/zstd; do
  printf '# fake module made by verify-compat-probes.test.sh\n' >"$fake_dir/$mod.py"
done
fake_exit=0
fake_out=$(PYTHONPATH="$fake_dir" uv run --python 3.13 --no-project --with "$te_pin" \
  "$probes" 2>&1) || fake_exit=$?
rm -rf "$fake_dir"
fake_fails=$(grep -c '^FAIL ' <<<"$fake_out" || true)
fake_missing=""
for id in removed-pep594-aifc removed-module-asyncore removed-pep594-audioop \
  new-module-compression new-module-compression-zstd; do
  grep -q "^FAIL $id (py3\.13): expected " <<<"$fake_out" || fake_missing="$fake_missing $id"
done
if [ "$fake_exit" -ne 0 ] && [ "$fake_fails" -eq 5 ] && [ -z "$fake_missing" ] \
  && grep -qxF "removed-pep594-cgi: ok" <<<"$fake_out"; then
  pass=$((pass + 1))
else
  fail_test "fake modules on PYTHONPATH make exactly their five claims fail on py3.13 (exit $fake_exit, $fake_fails FAIL lines, missing:${fake_missing:- none})"
  printf '%s\n' "$fake_out" >&2
fi

# --- 13. the module is split into three files of at most 800 lines -----------
for name in verify_compat_probes.py compat_table.py compat_probe_helpers.py; do
  file="$repo_root/dev/bin/$name"
  if [ ! -f "$file" ]; then
    fail_test "$name exists"
    continue
  fi
  lines=$(wc -l <"$file" | tr -d ' ')
  if [ "$lines" -le 800 ]; then
    pass=$((pass + 1))
  else
    fail_test "$name has at most 800 lines (has $lines)"
  fi
done

# --- 14. the siblings load from the directory of the file, from any cwd -----
split_dir=$(mktemp -d)
alone_dir=$(mktemp -d)
other_dir=$(mktemp -d)
cp "$probes" "$split_dir/" && cp "$probes" "$alone_dir/"
siblings_ok=1
for name in compat_table.py compat_probe_helpers.py; do
  cp "$repo_root/dev/bin/$name" "$split_dir/" 2>/dev/null || siblings_ok=0
done
split_exit=0
split_out=$(cd "$other_dir" && python3 "$split_dir/verify_compat_probes.py" \
  --check-table-only --table "$real_table" 2>&1) || split_exit=$?
if [ "$siblings_ok" -eq 1 ] && [ "$split_exit" -eq 0 ]; then
  pass=$((pass + 1))
else
  fail_test "a copy with its siblings, run from another directory, passes --check-table-only (exit $split_exit, siblings $siblings_ok)"
  printf '%s\n' "$split_out" >&2
fi

alone_exit=0
alone_out=$(cd "$other_dir" && python3 "$alone_dir/verify_compat_probes.py" \
  --check-table-only --table "$real_table" 2>&1) || alone_exit=$?
if [ "$alone_exit" -ne 0 ] \
  && { [[ "$alone_out" == *compat_table* ]] || [[ "$alone_out" == *compat_probe_helpers* ]]; }; then
  pass=$((pass + 1))
else
  fail_test "a copy alone in an empty directory fails and names a missing sibling (exit $alone_exit)"
  printf '%s\n' "$alone_out" >&2
fi

# --- 15. the public names stay on the module loaded by file path -------------
load_exit=0
load_out=$(cd "$other_dir" && python3 - "$split_dir/verify_compat_probes.py" "$real_table" 2>&1 <<'PYEOF'
import importlib.util
import sys
from pathlib import Path

path, table = sys.argv[1], Path(sys.argv[2])
spec = importlib.util.spec_from_file_location("verify_compat_probes", path)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
names = ["parse_table_items", "validate_row_coverage", "validate_exemptions",
         "validate_against_compat_table", "ASSERTIONS", "EXEMPT_ITEMS"]
missing = [n for n in names if not hasattr(mod, n)]
if missing:
    sys.exit(f"missing names: {missing}")
count = len(mod.parse_table_items(table.read_text()))
if count != 102:
    sys.exit(f"parse_table_items returned {count} items, want 102")
PYEOF
) || load_exit=$?
if [ "$siblings_ok" -eq 1 ] && [ "$load_exit" -eq 0 ]; then
  pass=$((pass + 1))
else
  fail_test "loading a copy by file path from another directory exposes the six names and 102 items (exit $load_exit)"
  printf '%s\n' "$load_out" >&2
fi
rm -rf "$split_dir" "$alone_dir" "$other_dir"

# --- 16. the sweep runs on macOS /bin/bash 3.2 --------------------------------
# The sweep is not run here (it is not part of CI). Its code lines must not use
# what bash 3.2 lacks: mapfile, readarray, associative arrays.
sweep="$repo_root/dev/tests/sweep-compat-table.test.sh"
sweep_code=$(grep -v '^[[:space:]]*#' "$sweep")
if ! grep -Eq '(^|[^[:alnum:]_])(mapfile|readarray|declare -A)([^[:alnum:]_]|$)' <<<"$sweep_code"; then
  pass=$((pass + 1))
else
  fail_test "sweep-compat-table.test.sh uses no bash 4 builtin (mapfile, readarray, declare -A)"
fi
echo "verify-compat-probes.test.sh: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
