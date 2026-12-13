# Design: Add a compat-table verify script to the release preflight

## Architecture fit

claude-strunk's executable surface today is `dev/bin/release` (shim),
`dev/bin/release-checks` (preflight), `dev/bin/lint-skills` (skill structure
validator, PRD 00003), and `.github/workflows/lint.yml` (CI gate calling
`lint-skills`). This PRD adds a sibling checker at the same layer:
`dev/bin/verify-compat` (bash driver, matching `lint-skills`'s style) plus
`dev/bin/verify_compat_probes.py` (the probe file the driver runs under five
interpreters via `uv run --python`). It wires into the two existing call
sites exactly as `lint-skills` did: `dev/bin/release-checks` (append one
call) and `.github/workflows/lint.yml` (append one step) — no new
abstraction layer, no new directory.

Unlike `lint-skills`, this checker needs multiple Python interpreters, which
the repo has never invoked before; `uv run --python <ver>` is the only new
runtime dependency, and `uv` is already a documented prerequisite for this
PRD per its own "Dependencies" section.

## Module placement

- **New file**: `dev/bin/verify-compat` (executable, mode 100755) — bash
  driver.
- **New file**: `dev/bin/verify_compat_probes.py` — the probe/assertion
  manifest and runner. Not executable (runs through `uv run`, per the PRD's
  own task 1 acceptance note); no shebang needed, but one line
  (`#!/usr/bin/env python3`) is harmless and matches convention — omit the
  exec bit regardless.
- **Edit**: `dev/bin/release-checks` — append one call to
  `dev/bin/verify-compat`, after the existing `dev/bin/lint-skills` call.
- **Edit**: `.github/workflows/lint.yml` — append one step calling
  `dev/bin/verify-compat` (the CI workflow already exists, so the PRD's
  conditional "if a CI lint workflow exists, add a step" applies).

## Interfaces & contracts

### `dev/bin/verify_compat_probes.py`

```
Usage: uv run --python <ver> [--with typing_extensions] dev/bin/verify_compat_probes.py
  No CLI args. Reads sys.version_info to decide which assertions apply.
Exit: 0 all applicable assertions passed; 1 one or more failed
Output per failure (one line, to stdout):
  "FAIL <claim_id> (py<major>.<minor>): expected <expected>, got <actual>"
Output on success (to stdout):
  "<claim_id>: ok" for each assertion that ran (one line each) — the driver
  aggregates these across interpreters for the summary line; this file
  itself prints no multi-interpreter summary, it only knows its own
  interpreter's `sys.version_info`.
```

Internal shape — a flat manifest, one entry per claim, each a `dict` (or
`NamedTuple`; either is fine, pick one and use it uniformly):

```python
ASSERTIONS = [
    {
        "id": "pep758-except-syntax",          # unique, kebab-case, stable
        "row": "Added in 3.14 > New syntax > except A, B:",  # table section/row text, for traceability
        "boundary": (3, 14),                   # sys.version_info[:2] at/after which "after" applies
        "probe": _probe_pep758_except_syntax,  # callable(side: "before"|"after") -> None; raises AssertionError on mismatch
    },
    ...
]
```

Each `probe` callable takes one argument, the literal string `"before"` or
`"after"`, and must raise `AssertionError` (with a message naming expected
vs. actual) when the claim does not hold for that side. The runner decides
which side applies from `sys.version_info[:2] >= entry["boundary"]`, and
calls the probe **only for the side matching the running interpreter** —
this is what "checked on both sides of its version boundary" means in
practice: the full matrix of before/after is covered by running the *same*
manifest under *every* interpreter 3.11-3.15, not by one interpreter testing
both sides of itself. A 3.12-boundary claim still has a genuine "before"
side on the 3.11 floor interpreter, so it always runs on both sides across
the five-interpreter matrix; a claim is skipped entirely only when its
boundary is outside the 3.11-3.15 range on both sides (none in this
manifest, by the "boundary falls inside 3.11-3.15" requirement).

Runner body (`if __name__ == "__main__":`):

```python
major_minor = sys.version_info[:2]
failures = []
for entry in ASSERTIONS:
    side = "after" if major_minor >= entry["boundary"] else "before"
    try:
        entry["probe"](side)
        print(f"{entry['id']}: ok")
    except AssertionError as e:
        failures.append(f"FAIL {entry['id']} (py{major_minor[0]}.{major_minor[1]}): {e}")
for line in failures:
    print(line)
sys.exit(1 if failures else 0)
```

Version-gated syntax (PEP 758's `except A, B:`, and any future `type X = …`
/ PEP 695 probes if added) is **never written as literal code** in this
file — it is exercised only through `compile(source_string, "<probe>", "exec")`
inside the probe function, wrapped in a `try: ... except SyntaxError:`. This
is what lets the file parse unmodified on 3.11 (the PRD's own task 1
acceptance criterion): a literal `except A, B:` anywhere in the file would
itself be a `SyntaxError` on every interpreter, 3.11 included, since 3.14's
new grammar isn't retroactive.

Example probe bodies (illustrative, not exhaustive — the implementor writes
the full ~20-30-entry manifest; these fix the pattern every probe follows):

```python
def _probe_pep758_except_syntax(side):
    src = "try:\n    pass\nexcept ValueError, TypeError:\n    pass\n"
    if side == "before":
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError:
            return
        raise AssertionError("expected SyntaxError compiling unparenthesized except, got none")
    else:
        try:
            compile(src, "<probe>", "exec")
        except SyntaxError as e:
            raise AssertionError(f"expected compile() to succeed, got SyntaxError: {e}")

def _probe_typing_typeis(side):
    import typing
    if side == "before":
        if hasattr(typing, "TypeIs"):
            raise AssertionError("expected typing.TypeIs absent, found present")
    else:
        if not hasattr(typing, "TypeIs"):
            raise AssertionError("expected typing.TypeIs present, found absent")

def _probe_copy_replace(side):
    import copy
    if side == "before":
        if hasattr(copy, "replace"):
            raise AssertionError("expected copy.replace absent, found present")
    else:
        if not hasattr(copy, "replace"):
            raise AssertionError("expected copy.replace present, found absent")

def _probe_typing_extensions_typeis_backport(side):
    # Runs on every interpreter (boundary (3, 11) — "after" is every side,
    # the floor itself): the backport must be importable and expose TypeIs
    # everywhere 3.11-3.15, independent of whether stdlib typing.TypeIs
    # exists yet. This is the probe dispatch 2's fallback review flagged as
    # missing — it is what actually exercises `--with typing_extensions`.
    import typing_extensions
    if not hasattr(typing_extensions, "TypeIs"):
        raise AssertionError("expected typing_extensions.TypeIs present on all interpreters, found absent")
```

The `typing_extensions`-dependent probes (TypeIs/ReadOnly backport presence,
per the PRD's Dependencies note: "run those via `uv run --with
typing_extensions`") assert the backport module itself imports and exposes
the symbol — not the stdlib name's presence/absence, which the
`typing-typeis`/`typing-readonly` rows above already cover. Their boundary
is `(3, 11)` (the floor), so every interpreter runs the "after" branch: the
backport is expected to work everywhere, which is the entire point of a
"pre-3.13 alternative" — a backport that stopped working on 3.13+ would
still be worth flagging, since code relying on it should not silently break
when the floor is raised. These probes import `typing_extensions` lazily
inside the probe body, not at module top level — a top-level import would
make the whole probe file fail to parse/run under an interpreter the driver
calls with no `--with typing_extensions`. The chosen driver design (below)
always passes `--with typing_extensions` on every interpreter, so in
practice the import always succeeds, but the lazy-import discipline keeps
each probe correct in isolation and decoupled from the driver's current
flag choice.

**Manifest coverage** (the ~20-30 assertions; `id` / table row / boundary —
full probe bodies are the implementor's task, not re-derived here):

| id | row | boundary |
|---|---|---|
| `pep758-except-syntax` | Added in 3.14 > New syntax > `except A, B:` | 3.14 |
| `pep695-type-alias-syntax` | Added in 3.12 > New syntax > `type X = int` | 3.12 |
| `pep695-generic-function-syntax` | Added in 3.12 > New syntax > `def foo[T](x: T)` | 3.12 |
| `removed-module-distutils` | Removed modules 3.12 > `distutils` | 3.12 |
| `removed-module-imp` | Removed modules 3.12 > `imp` | 3.12 |
| `removed-module-asynchat` | Removed modules 3.12 > `asynchat` | 3.12 |
| `removed-api-pathlib-link-to` | Removed APIs 3.12 > `pathlib.Path.link_to` | 3.12 |
| `removed-api-ssl-wrap-socket` | Removed APIs 3.12 > `ssl.wrap_socket` | 3.12 |
| `removed-api-configparser-safeconfigparser` | Removed APIs 3.12 > `configparser.SafeConfigParser` | 3.12 |
| `removed-api-unittest-assertequals` | Removed APIs 3.12 > `unittest.TestCase.assertEquals` | 3.12 |
| `typing-typeis` | Added in 3.13 > Typing additions > `typing.TypeIs` | 3.13 |
| `typing-readonly` | Added in 3.13 > Typing additions > `typing.ReadOnly` | 3.13 |
| `typevar-pep696-default` | Added in 3.13 > Typing additions > PEP 696 TypeVar defaults | 3.13 |
| `copy-replace` | Added in 3.13 > Typing additions > `copy.replace()` | 3.13 |
| `typing-extensions-typeis-backport` | Added in 3.13 > Typing additions, pre-3.13 alternative column: `typing_extensions.TypeIs` | (3, 11) |
| `typing-extensions-readonly-backport` | Added in 3.13 > Typing additions, pre-3.13 alternative column: `typing_extensions.ReadOnly` | (3, 11) |
| `removed-pep594-aifc` | Removed in 3.13, prose sentence: `PEP 594 "dead battery" modules: aifc, audioop, cgi, ...` | 3.13 |
| `removed-pep594-telnetlib` | Removed in 3.13, same prose sentence: `..., telnetlib, ...` | 3.13 |
| `removed-pep594-crypt` | Removed in 3.13, same prose sentence: `..., crypt, ...` | 3.13 |
| `removed-lib2to3` | Removed in 3.13, prose sentence: `Also removed in 3.13: lib2to3 / 2to3` | 3.13 |
| `removed-tkinter-tix` | Removed in 3.13 > Additional removals > `tkinter.tix` | 3.13 |
| `removed-unittest-makesuite` | Removed in 3.13 > Additional removals > `unittest.makeSuite` | 3.13 |
| `removed-typing-io` | Removed in 3.13 > Additional removals > `typing.io` | 3.13 |
| `new-module-annotationlib` | Added in 3.14 > New modules > `annotationlib` | 3.14 |
| `new-module-compression` | Added in 3.14 > New modules > `compression` | 3.14 |
| `new-module-string-templatelib` | Added in 3.14 > New modules > `string.templatelib` | 3.14 |
| `removed-ast-bytes` | Added in 3.14 > Removed APIs > `ast.Bytes` | 3.14 |
| `removed-pty-master-open` | Added in 3.14 > Removed APIs > `pty.master_open` | 3.14 |
| `removed-sqlite3-version` | Added in 3.14 > Removed APIs > `sqlite3.version` | 3.14 |
| `new-module-profiling` | Added in 3.15 > New modules > `profiling` | 3.15 |
| `new-builtin-frozendict` | Added in 3.15 > New builtins > `frozendict` | 3.15 |
| `new-builtin-sentinel` | Added in 3.15 > New builtins > `sentinel` | 3.15 |
| `typing-typeform` | Added in 3.15 > Typing additions > `typing.TypeForm` | 3.15 |
| `removed-no-type-check-decorator` | Removed in 3.15 > Removed APIs > `typing.no_type_check_decorator` | 3.15 |

33 rows: slightly above the PRD's "~20-30" guideline, acceptable since the
Phase 0 acceptance criterion only requires `>=20` with no stated ceiling;
the implementor may drop a row that turns out non-mechanical (e.g. if
`frozendict`/`sentinel` land as a different import path than the table
implies — verify against the live interpreter during Phase 0, don't guess).
Deprecated-but-still-works rows (e.g. `datetime.utcnow()`) and behavioral
(non-presence) rows this PRD's Requirements don't name (e.g. `isinstance()`
with runtime protocols — deliberately excluded already, per the PRD's
"deletes the isinstance-flip... row" note) are out of scope: they have no
hard presence/absence or compile/no-compile boundary to assert, only a
"still works, now warns" shift that a mechanical `hasattr`/`compile` probe
cannot characterize without also parsing warning text, which is out of
scope per the PRD's "judgment stays prose-verified" split.

### `dev/bin/verify-compat`

```
Usage: dev/bin/verify-compat   (no args)
Exit: 0 all five interpreters green; 1 any interpreter failed
Output: each failure line from verify_compat_probes.py, prefixed with
  nothing extra (the probe file's own "FAIL <claim_id> (py3.NN): ..." line
  is already self-describing) printed as the interpreters run; on success,
  "verify-compat: <n> assertions x 5 interpreters, 0 failures"
```

```bash
#!/usr/bin/env bash
set -euo pipefail

versions=(3.11 3.12 3.13 3.14 3.15)
total_ok=0
total_fail=0
fail=0

for v in "${versions[@]}"; do
  out=$(uv run --python "$v" --no-project --with typing_extensions \
    dev/bin/verify_compat_probes.py) || fail_exit=$?
  echo "$out" | grep '^FAIL ' || true
  ok_count=$(echo "$out" | grep -c ': ok$' || true)
  fail_count=$(echo "$out" | grep -c '^FAIL ' || true)
  total_ok=$((total_ok + ok_count))
  total_fail=$((total_fail + fail_count))
  if [ "${fail_exit:-0}" -ne 0 ]; then
    fail=1
  fi
  unset fail_exit
done

if [ "$fail" -eq 0 ]; then
  echo "verify-compat: $total_ok assertions x 5 interpreters, 0 failures"
  exit 0
fi
exit 1
```

(Illustrative shape, not byte-final: the implementor may use a temp file
instead of command substitution to avoid losing `set -o pipefail`
exit-status visibility through `|| fail_exit=$?`, matching `release-checks`'
and `lint-skills`' existing no-pipe-fragility discipline — the point fixed
here is the loop structure, the five versions, `--no-project --with
typing_extensions` on every call, and the two output lines, not the exact
quoting.) No piping into `head`/`tail` anywhere, matching the PRD's Must-have
and the repo's existing `release`/`release-checks`/`lint-skills` convention.

**Why `--with typing_extensions` on every interpreter, not just 3.11/3.12**:
the smallest-diff alternative would pass it conditionally per-version, but
that forks the driver's otherwise-identical five-iteration loop into two
branches for one dependency that is a no-op to install on 3.13+ (where
`typing_extensions` resolves and simply goes unused by any probe gated past
3.13). One invocation shape for all five interpreters is simpler to read and
to extend when a future probe needs a different package. See Alternatives
below.

**Interpreter download / caching.** `uv run --python <ver>` downloads a
managed interpreter on first use and caches it; the PRD's "requires `uv` on
PATH (interpreters download on first run, cached after)" dependency note
and its Success Criteria "completes in a few minutes with a warm uv cache"
both already account for this — no extra driver logic needed, `uv` owns the
cache.

**Git mode bit.** Per the PRD's task 2: stage with
`git add --chmod=+x dev/bin/verify-compat` rather than a plain `chmod +x`
followed by `git add` — this is the one mechanical step the design doc can
pin exactly, since `git ls-files -s dev/bin/verify-compat` showing mode
100755 is a literal acceptance criterion.

### `dev/bin/release-checks` (edit)

Append, after the existing `dev/bin/lint-skills` call:

```bash
dev/bin/verify-compat
```

No argument, same CWD-is-repo-root assumption as the existing calls; `set
-euo pipefail` already active, so a non-zero exit aborts the preflight.

### `.github/workflows/lint.yml` (edit)

Append one step, as the final step in the job — after the existing
`lint-skills regression tests` step, since `verify-compat` is the slowest
step (multiple interpreter downloads) and a fast-failing lint should fail
before a slow one starts when both are broken:

```yaml
      - name: verify compat table
        run: dev/bin/verify-compat
```

No new dependency declared in the workflow: `uv` is not preinstalled on
`ubuntu-latest` by default, so this step additionally needs an `astral-sh/setup-uv`
step (or equivalent) **before** it if one is not already present elsewhere
in the workflow. (`actions/checkout@v4` is the only action referenced today
per PRD 00003's design — this PRD is the first to need `uv` in CI.) Add:

```yaml
      - name: install uv
        uses: astral-sh/setup-uv@v5
```

placed right after `actions/checkout@v4`, before the `lint skills` step —
installing `uv` early costs nothing for the steps that don't need it and
keeps one setup step rather than duplicating it closer to the new step.

## Data flow

1. **Local preflight**: `dev/bin/release` → `release-plugin` → `dev/bin/release-checks`
   → SKILL.md-presence loop → `dev/bin/lint-skills` → `dev/bin/verify-compat`
   → five sequential `uv run --python <v> ... verify_compat_probes.py`
   invocations → aggregated exit code → `set -euo pipefail` propagates a
   non-zero exit as an aborted release, exactly as `lint-skills` already
   does.
2. **CI**: push/PR → `actions/checkout` → `astral-sh/setup-uv` (new) →
   `lint-skills` → manifest `jq` checks → `shellcheck` → `verify-compat` (new)
   → `lint-skills` regression tests → job status. Same binary, same behavior
   as local; CI's only addition over local is the explicit `uv` install step
   (a developer machine is assumed to already have `uv` on PATH, matching the
   PRD's "requires uv on PATH" dependency note).

## Reuse inventory

- `dev/bin/release-checks`, `dev/bin/lint-skills` — reused as the call-site
  and style template (shebang, `set -euo pipefail`, no `head`/`tail` piping,
  deferred/aggregated exit rather than exit-on-first-failure, plain stdout
  violation lines). `lint-skills`' "accumulate all violations, exit once at
  the end" pattern is reused directly for `verify-compat`'s per-interpreter
  loop.
- `.github/workflows/lint.yml` — reused as the CI call site; this PRD's new
  step is additive, same as PRD 00003's own design predicted ("a second
  checker slots in beside it without restructuring").
- `skills/check-python-compat/references/compat-table.md` — the manifest's
  single source of truth for every `row` field; read directly, not
  paraphrased, so each assertion's `row` string is traceable back to an
  exact table line.
- Nothing found for: an existing multi-interpreter test runner, a `uv run`
  invocation, or a Python probe/assertion file anywhere in this repo.
  Greps tried: `rg -n "uv run" dev/bin/` (empty), `rg -n "typing_extensions"
  -S .` (hits only the compat-table prose and the PRDs, no code),
  `rg -n "\.py$" --files -g '!docs/**'` via `rg --files -g '*.py'` (no
  Python files exist in the repo today — `verify_compat_probes.py` is the
  repo's first). `astral-sh/setup-uv` was not found in `.github/workflows/`
  (only `actions/checkout@v4` is used today, confirmed against PRD 00003's
  design and the live `lint.yml` file) — it is a new action reference, not a
  reuse.

## Alternatives considered

1. **One combined bash+Python file, no separate probe file** (smallest
   diff): fold the manifest into `dev/bin/verify-compat` itself as a Python
   heredoc per interpreter call. Pro: one file instead of two. Con: the
   PRD's own Module list names `dev/bin/verify_compat_probes.py` as a
   separate file explicitly, and a heredoc-embedded Python manifest of
   ~30 entries inside a bash script is materially harder to read, diff, and
   lint (no Python syntax highlighting/tooling applies to a quoted heredoc).
   Rejected — PRD's Implementation section already fixes the two-file
   split; not a style preference to re-litigate.
2. **Conditional `--with typing_extensions`, only on 3.11/3.12 calls**
   (smaller invocation footprint): two branches in the driver loop, flag
   added only for the two interpreters where the backport actually matters.
   Pro: slightly faster on 3.13+ (no unnecessary resolve). Con: forks the
   otherwise-uniform five-iteration loop for a dependency that costs
   nothing extra to resolve on newer interpreters (`uv` caches resolution),
   and makes the loop harder to extend if a future probe needs a different
   package on a different subset of versions — the uniform call is one line
   to extend (add to one `--with` list), the conditional version needs a
   new branch. Rejected in favor of the uniform call (chosen, below).
3. **Chosen: separate `verify_compat_probes.py` manifest file, uniform
   `uv run --python <v> --no-project --with typing_extensions
   verify_compat_probes.py` invocation across all five interpreters,
   `compile()`-gated syntax probes, `hasattr`/`import` presence probes for
   everything else.** This is the PRD's own specified module split, keeps
   every interpreter call identical (easiest to extend with a sixth
   interpreter later, e.g. when 3.16 ships), and keeps version-gated syntax
   entirely inside `compile()` strings so the probe file itself parses
   unmodified on 3.11 — the PRD's explicit task 1 acceptance criterion.

## Risks & edge cases

- **A table row's "removed"/"added" claim turns out to need more than
  `hasattr`/`compile()` to characterize** (e.g. a behavioral-change row like
  `functools.partial` becoming a method descriptor in 3.14 needs an actual
  call, not just presence). The manifest above sticks to presence/absence
  and compile/no-compile rows, which the PRD's Must-have list scopes to
  ("import, hasattr, compile-of-syntax-string, small behavior probes"); a
  future table row needing a genuine behavior probe (e.g. constructing a
  class and checking `isinstance(getattr(Cls, 'p'), staticmethod)`) is a new
  assertion in the same manifest shape, not a redesign — the `probe`
  callable contract (`side -> None | AssertionError`) already supports
  arbitrary probe bodies, not just `hasattr`.
- **CI needing `astral-sh/setup-uv` is new surface for this repo** (first
  third-party action beyond `actions/checkout`). Pinned to a major version
  tag (`@v5`) matching the repo's existing `actions/checkout@v4` pinning
  convention (major-version tag, not a floating `@main` or a full SHA) —
  consistent with "no third-party actions beyond checkout" being the *old*
  constraint from PRD 00003's design, which this PRD's own Implementation
  section supersedes by explicitly requiring `uv`.
- **Likely next changes after this PRD**: (1) PRD 00008/00004 already
  cover table-content accuracy; a future PRD extending the compat floor past
  3.15 (e.g. adding 3.16) extends `versions=()` in the driver and adds rows
  to the manifest — both are additive, nothing here boxes that in; (2) the
  PRD's own "nice to have" (listing table rows with no probe) is a natural
  follow-up: a small script diffing the manifest's `row` strings against
  the live `compat-table.md` headings, left out of this design since it's
  explicitly optional and the PRD's Must-have list doesn't require it for
  Phase 0-2's acceptance criteria.
- **Interpreter download cost on a cold CI cache.** `uv`'s managed-Python
  download for five interpreters on a fresh GitHub Actions runner (no
  persistent cache by default) is the main risk to the PRD's own "completes
  in a few minutes with a warm uv cache" success criterion *in CI
  specifically* (local runs accumulate a warm cache across invocations; CI
  runners don't, unless a cache step is added). Out of scope for this PRD's
  Must-haves (which name local `release-checks` and an optional CI step, not
  CI runtime budget); a `uv` cache action (`astral-sh/setup-uv` supports
  `enable-cache: true`) is a reasonable follow-up, not required here.

## Test strategy outline

Same convention as PRD 00003/`lint-skills`: this repo has no test framework
(docs-only-coverage-gate), so the PRD's own acceptance criteria *are* the
tests, run as shell invocations:

1. **Phase 1 task 1 (parses on 3.11):** `uv run --python 3.11 --no-project
   dev/bin/verify_compat_probes.py` must run to completion (exit 0 or 1, not
   a `SyntaxError` traceback) — proves no version-gated syntax leaked into
   literal code.
2. **Phase 1 task 2 (green on all five):** `dev/bin/verify-compat` with the
   corrected (post-00004) table in place must exit 0 and print the
   `<n> assertions x 5 interpreters, 0 failures` summary.
3. **Phase 1 task 3 (detects a falsified claim — regression-test intent,
   per `testing.md`):** temporarily invert one `boundary`/expected-side pair
   in the manifest (e.g. flip `pep758-except-syntax`'s expectation so
   "before" expects a successful compile), run `dev/bin/verify-compat`,
   confirm it fails naming that exact claim and interpreter, then revert the
   inversion before committing. Watch it fail once against the inverted
   code, per the mandatory fail-first discipline for a defect-detection
   claim.
4. **Phase 2 task 1 (release-checks integration):** with the same
   deliberate inversion from step 3 in place, run `dev/bin/release-checks`
   and confirm non-zero exit; revert and confirm exit 0.
5. **Phase 2 task 2 (CI step):** no local-runnable proof beyond trusting the
   YAML; the first real CI run on the PR itself is the acceptance evidence,
   same as PRD 00003's CI step had no local equivalent either.

Coverage-gate marking for this PRD's changed files: `reviewed`, with the
above five shell invocations as the "tests" line (not `n/a` — like PRD
00003, this PRD ships real executable code, not docs).

## Review log

dispatch 1 (claude): cardinal-sin 0, blocker 0, non-blocker 4, question 1

- Non-blocking: "31 rows: comfortably inside the PRD's '~20-30' band" is
  factually wrong — 31 is above the stated band, though the PRD's actual
  acceptance criterion (`>=20`) has no upper bound, so this doesn't block
  planning.
- Non-blocking: the sentence on a 3.12-boundary claim's "before" side
  ("has no 'before' side once the floor itself is 3.11 — it does") is
  self-contradictory wording; the intended meaning (a 3.12-boundary claim
  still has a before side on the 3.11 floor interpreter) stands.
- Non-blocking: the CI step-placement note first says order doesn't matter,
  then fixes it as last — the two clauses read as contradictory even though
  the final instruction (append after `lint-skills regression tests`) is
  unambiguous on its own.
- Non-blocking: the driver's `|| fail_exit=$?` pattern is flagged by the
  design itself as non-final; `pipefail` doesn't actually apply to that line
  (no pipe present, only command-substitution exit capture) — implementor
  should confirm `fail_exit` scoping per iteration during Phase 1, no design
  change needed now.
- Question: `astral-sh/setup-uv@v5` pin is unverified against the action's
  currently published major version; confirm (or use whatever major is
  current) at implementation time.

Positive verification: all 31 manifest rows checked against the live
`compat-table.md` — every `row`/boundary pairing matches exactly (dispatch 2
below found this incomplete for 4 rows — superseded there). `lint.yml`
confirmed to reference only `actions/checkout@v4` today. No PRD must-have
left uncovered; the deferred nice-to-have ("list rows with no probe") is
legitimately optional. No cardinal-sin patterns apply (no stateful/production
write path, no secrets, no auth, no data deletion).

dispatch 2 (claude-fallback): cardinal-sin 0, blocker 1, non-blocker 1, question 0

codex dispatch failed (`sandbox_apply: Operation not permitted` blocked its
sandboxed file reads, same failure class PRD 00003's dispatch 2 hit) —
degraded to a fresh Claude reviewer per the codex-outage rule. Codex did
confirm, via web search before failing on local reads, that `uv run --python
<ver> --no-project --with typing_extensions` is valid flag usage and that
`astral-sh/setup-uv@v5` is a real, currently published action ref — this
resolves dispatch 1's open question.

- Blocker (fixed): the design's own "Why `--with typing_extensions`"
  rationale claims to verify the stdlib pre-3.13 fallback works, but no
  manifest row ever imported or asserted anything about `typing_extensions`
  itself — `typing-typeis`/`typing-readonly` only probed the stdlib `typing`
  module. Fixed: added `typing-extensions-typeis-backport` and
  `typing-extensions-readonly-backport` rows (boundary `(3, 11)`, always
  "after") asserting the backport module imports and exposes the symbol on
  every interpreter, plus an example probe body.
- Non-blocking (fixed): four `row` fields (`removed-pep594-aifc`,
  `-telnetlib`, `-crypt`, `removed-lib2to3`) cited a fabricated table
  subsection ("PEP 594 dead batteries >", "> lib2to3") that doesn't exist in
  `compat-table.md` — the real text is flat prose under `## Removed in
  3.13`. Fixed: `row` fields now quote the actual prose sentence.

dispatch 3 (claude-fallback): cardinal-sin 0, blocker 0, non-blocker 1, question 1

codex dispatch failed again (`sandbox_apply: Operation not permitted`,
same failure class as dispatch 2) — degraded to a fresh Claude verifier.

- Confirmed closed: the backport-probe fix genuinely exercises `--with
  typing_extensions` — the driver's `uv run` call is uniform across all five
  interpreters (not gated to a subset), so the two new rows' probes always
  run with the package resolvable.
- Non-blocking: the four corrected `row` fields paraphrase rather than
  quote `compat-table.md` verbatim (dropped per-name backticks, truncated
  module list). Accepted as-is — `row` is traceability prose, not a string
  the manifest code pattern-matches, and the blocker's actual complaint
  (citing a fabricated subsection) is resolved.
- Question: the uniform `--with typing_extensions` call installs the
  package on 3.13+ interpreters where no boundary-gated-past-3.13 probe
  uses it — already a deliberate, logged tradeoff (Alternatives section),
  not a new open item.

No cardinal sins or blockers remain.