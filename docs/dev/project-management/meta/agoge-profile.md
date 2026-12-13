# Agoge strategy profile: claude-strunk

strunk is a Claude Code plugin: 14 markdown skills, one SessionStart hook, and bash/Python maintainer scripts. There is no app, server, UI or database.

## Surfaces

All results below come from a scratch clone of HEAD `d600b83` on macOS, 2026-12-13, unless a line says otherwise.

### Setup for every lane

```bash
set -eu
S=<lane scratch root, written out>
export GIT_CEILING_DIRECTORIES="$S"
mkdir -p "$S/tmp"
git clone -q /Users/bob/git/src/github.com/buvis/claude-strunk "$S/clone"
export TMPDIR="$S/tmp" UV_CACHE_DIR="$S/uv-cache" PYTHONDONTWRITEBYTECODE=1 UV_PYTHON_DOWNLOADS=never
cd "$S/clone"
sed -i '' "s#/tmp/vc-crosscheck#$S/tmp/vc-crosscheck#g" dev/tests/verify-compat-table-crosscheck.test.sh
```

- A clone's `origin` is the real target. Never push from it.
- The `sed` line is needed because that test writes a fixed `/tmp` path, outside scratch.
- macOS `mktemp` with no template may ignore `TMPDIR`. The test scripts remove their own temp dirs.
- Local hooks block some command shapes: bash `cat` and `grep`, `$@` wrappers in shell functions, and bare `done/` paths. Write commands out one by one.

### Test suites and checks (all run, all green)

| Command (from `$S/clone`) | Result |
|---|---|
| `dev/bin/lint-skills` | 14 skills, 0 violations |
| `dev/tests/lint-skills.test.sh` | 13 passed, 0 failed |
| `dev/bin/verify-compat` | 170 assertions x 5 interpreters, 0 failures; prints DeprecationWarnings for `ast.Bytes` and `sqlite3.version` |
| `dev/tests/verify-compat-probes.test.sh` | 12 passed, 0 failed |
| `dev/tests/verify-compat-table-crosscheck.test.sh` | 2 passed, 0 failed |
| `dev/bin/release-checks` | exit 0 |
| `shellcheck dev/bin/lint-skills` | exit 0 |
| `jq empty .claude-plugin/plugin.json .claude-plugin/marketplace.json` | exit 0, both at version 0.2.0 |

Tools present: bash (Homebrew, plus `/bin/bash` 3.2.57), jq, shellcheck, uv, Python 3.11 to 3.15 (and `/usr/bin/python3` 3.9.6), claude 2.1.345, gh (authenticated), git.

No test covers `hooks/inject_doctrine.py` or the `harvest-debt` marker regex.

### CLI and plugin entry points

- `claude plugin validate "$S/clone"`: passes, 1 warning (`ICON_MISSING`).
- Hook: `env CLAUDE_PLUGIN_ROOT="$S/clone" sh -c 'python3 "${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py"'` prints 497 bytes, identical in size to `hooks/doctrine.txt`. With `STRUNK_NO_DOCTRINE=1` it prints 0 bytes. It also runs on Python 3.9.6.
- Headless load (run from an empty dir such as `$S/session`):

  ```bash
  claude -p "Reply with the single word ok." --model haiku --plugin-dir "$S/clone" --setting-sources project --strict-mcp-config --no-session-persistence --output-format stream-json --verbose --include-hook-events > out.jsonl 2> err.txt
  ```

  Half works. The `init` event lists `strunk@inline` 0.2.0 and all 14 `strunk:` skills, and `SessionStart:startup` succeeds with 497 bytes. The model turn then fails: `Failed to refresh OAuth token: can't save to the Keychain`. Exit 1, cost 0. So skill triggering and skill behaviour under a model cannot be run here.
- `claude plugin details strunk --plugin-dir ...` is not a valid form (`unknown option`). Projected token cost was not measured.

### Release path

- `dev/bin/release [patch|minor|major]` runs `git pull --ff-only` in `../claude-plugins`, then execs `../claude-plugins/scripts/release-plugin`. That sibling exists.
- `release-plugin` commits, tags and pushes both repos. Never run it in the target or against the real sibling.
- **Not established:** an offline rehearsal against bare scratch origins. The local warden gate held `dev/bin/release` as "needs review" and nothing ran. Do not rephrase the command to get past the gate. Run it only if the gate is cleared by its normal approval route; otherwise report release execution as `unverified`.

### Remote and CI

- `.github/workflows/lint.yml` has never run. GitHub lists no workflows and no runs.
- Remote `master` is `e6dd440`, 70 commits behind local HEAD. It lacks `lint.yml`, `hooks/`, `dev/bin/lint-skills` and `dev/bin/verify-compat`. Tag `v0.2.0` is on the remote.

### Not present

- Browser surface: no tracked html, svelte, jsx, vue, css, ts or js files and no `package.json`. (A Playwright browser cache exists on this machine, but there is nothing to point it at.)
- Database: no `.sql` files, no database config, no code that opens a store.
- Server: none. `localhost:3000` appears only as example text in `skills/e2e-testing/SKILL.md`.

### Leads seen during recon (not triaged)

- Central `buvis/claude-plugins` marketplace still describes strunk as "Python, Rust, and Svelte". This repo says "Python, Rust, and the web".
- `CHANGELOG.md` `[Unreleased]` has no visible entry for `dev/bin/verify-compat`, which `release-checks` and CI now run.
- `dev/tests/verify-compat-table-crosscheck.test.sh` writes a fixed path in `/tmp`, so parallel runs can collide.

## Per-specialist strategy

| Specialist | Verdict | Tactics or reason |
|---|---|---|
| walter (journeys) | **armed** | See below |
| heidi (integration, db) | **armed** (integration only, no db) | See below |
| judy (UX, browser) | **unarmed** | No browser surface: no tracked web files, no `package.json`, no server. |
| wendy (release truth) | **armed** | See below |
| peggy (performance) | **unarmed** | The only runtime code on a user path is the hook: median 11.0 ms, max 12.1 ms over 20 runs, against a 5 s timeout, injecting 497 bytes (limit 600). No server, data path or bundle to load. |
| trudy (runtime security) | **armed** | See below |

### walter

1. Install journey: `claude plugin validate "$S/clone"`, then the headless load command. Compare the 14 listed skills with the README table. Check the hook event.
2. Opt-out journey: repeat the load with `STRUNK_NO_DOCTRINE=1`; expect an empty hook output.
3. Maintainer journey: run every command in the test table. Also run `/bin/bash dev/bin/lint-skills` (bash 3.2) from the clone and from another cwd with an explicit skills path.
4. `harvest-debt` journey: build fixtures under `$S` with `strunk:` and `ponytail:` markers in `#`, `//`, `/* */`, `<!-- -->` and hidden directories. Run `rg -n '(#|//) ?(strunk|ponytail):' .` and compare with what the skill and the README promise.
5. `check-python-compat` journey: write snippets for each "Quick reference" row and compile them with `uv run --python 3.11 --no-project python <file>`. Check that each listed fix works on 3.11.
6. Following a skill's text by hand is not a model run. Report it as `mocked`.

### heidi

1. Hook contract: `jq . hooks/hooks.json`; run the hook command with a plugin root that contains spaces (clone to `"$S/dir with space/strunk"`), from an unrelated cwd, and with `doctrine.txt` removed (must exit 0).
2. Gate agreement: feed `dev/bin/lint-skills`, `dev/bin/release-checks` and the `lint.yml` steps the same bad fixtures (lowercase `skill.md`, version drift, missing reference) and report where they disagree.
3. Compat chain: `python3 dev/bin/verify_compat_probes.py --check-table-only` with `VERIFY_COMPAT_TABLE_PATH` pointing at mutated table copies in `$S`. Look for table rows that no assertion covers.
4. Release contract: compare `dev/bin/release` and `dev/bin/release-checks` with `/Users/bob/git/src/github.com/buvis/claude-plugins/scripts/release-plugin` (read only). Compare the strunk entry in both marketplaces with `jq '.plugins[] | select(.name=="strunk")'`.
5. Run the `lint.yml` steps locally in order. Note Linux differences that macOS hides (case-sensitive names, `sed -i`, preinstalled shellcheck). Report Linux behaviour as `mocked`.

### wendy

1. `git --git-dir="$S/clone/.git" log --oneline v0.2.0..HEAD -- . ':!docs/dev/project-management'` (37 commits). Check each `[Unreleased]` claim against `git diff v0.2.0..HEAD`, and each user-visible change against the changelog.
2. Execute the claims: `dev/bin/lint-skills`, `dev/bin/verify-compat`, the hook command with and without the opt-out, and `wc -c hooks/doctrine.txt`.
3. Check README claims (skill table, trigger lists, install commands, releasing steps) against frontmatter and both marketplace files.
4. Check released state read only: `git ls-remote --tags origin`, `gh run list`, `gh workflow list`.
5. Compare `v0.2.0` with HEAD through `git archive v0.2.0 | tar -x -C "$S/v020"`.

### trudy

Attack surface: a hook that runs `python3` at every session start, maintainer scripts that execute repo and sibling-repo code, one CI workflow, and skill text that steers a model's commands.

1. Hook: run it with a hostile cwd (planted `os.py` and `pathlib.py`), a hostile `PYTHONPATH`, a plugin root with spaces and shell metacharacters, and `doctrine.txt` replaced by a symlink or a huge file in a scratch copy.
2. `dev/bin/lint-skills "$S/hostile-skills"`: skill dirs and reference paths with spaces, newlines, leading dashes, glob characters and `../` traversal.
3. Release trust boundary (read, do not run): `dev/bin/release` pulls and then execs a sibling script; `release-plugin` uses `git add -A`.
4. CI: read `.github/workflows/lint.yml` for tag-pinned actions, missing `permissions:` block and `pull_request` execution of repo scripts.
5. Skills: review command-bearing text (`harvest-debt` reads untrusted comments into model context; `apply-design-system` allows browser MCP research; `web-security` gives a CSP example). Run `rg -n -i 'https?://|curl |WebFetch|mcp|npx ' skills`.
6. No live targets. Nothing here listens on a port.

## Mocking strategy

| External | State | Mock |
|---|---|---|
| Anthropic model turn | Fails on auth in the Bash shell | No useful mock. Skill triggering stays `unverified`; hand-followed skill steps are `mocked`. |
| GitHub push (release) | Must not be reached | Bare clones of both repos under `$S` as origins. Clone the work copies from those bare repos, never from the real ones. Report `mocked`. Subject to the warden hold above. |
| GitHub Actions `ubuntu-latest` | Never run | Run the workflow steps locally. Report `mocked`. |
| `/plugin marketplace add` and install from `buvis/claude-plugins` | Not attempted (would change the user's installed plugins) | `--plugin-dir` load of the scratch clone. Report install as `mocked`. |

PyPI (`typing_extensions`) was reached through `uv`, so it needs no mock.

## Authoring assignments

- Surface: `hooks/inject_doctrine.py` (output equals `doctrine.txt`, size at most 600 bytes, opt-out prints nothing, missing file exits 0) and the `harvest-debt` marker regex (both markers).
- Runner: plain bash tests in `dev/tests/`, in the style of `dev/tests/lint-skills.test.sh`, added as a step in `.github/workflows/lint.yml`.
- The master authors on a branch after the lanes report. Lanes put proposed tests in the finding's `fix` field.

## Pins and vetoes

Authorization: not asserted

## Freshness stamp

- Last recon: 2026-12-13
- Target HEAD: d600b83dae7c55f80258ce381fb4a0b218ec4228
