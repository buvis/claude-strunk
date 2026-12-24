# Agoge strategy profile: claude-strunk

strunk is a Claude Code plugin: 15 markdown skills, one SessionStart hook, and bash/Python maintainer scripts. There is no app, server, UI or database.

## Surfaces

All results below come from a scratch clone of HEAD `d504ed1` on macOS 27.0.1, 2026-12-24, unless a line says otherwise.

### Setup for every lane

```bash
set -eu
export GIT_CEILING_DIRECTORIES=<scratch, written out>
mkdir -p <scratch>/tmp <scratch>/logs <scratch>/session
git clone -q /Users/bob/git/src/github.com/buvis/claude-strunk <scratch>/clone
export TMPDIR=<scratch>/tmp UV_CACHE_DIR=<scratch>/uv-cache PYTHONDONTWRITEBYTECODE=1 UV_PYTHON_DOWNLOADS=never
cd <scratch>/clone
```

- A clone's `origin` is the real target. Never push from it.
- A write-scope hook blocks redirects to a path it cannot resolve. A loop with `$SCRATCH/logs/$n.log` was refused. Write each command and target path out literally.
- macOS `mktemp` with no template may ignore `TMPDIR`. The test scripts remove their own temp dirs.

### Test suites and checks (all run)

| Command (from the clone) | Result |
|---|---|
| `dev/bin/release-checks` | exit 0: lint-skills 15 skills 0 violations, check-catalog 0 violations, verify-compat 43 assertions x 5 interpreters 0 failures, hooks 19/0, rulings 90 passed 0 failed 0 skipped |
| `dev/tests/lint-skills.test.sh` | 126 passed, 0 failed |
| `dev/tests/check-catalog.test.sh` | 136 passed, 0 failed |
| `dev/tests/verify-compat-probes.test.sh` | 22 passed, 0 failed |
| `dev/tests/verify-compat-table-crosscheck.test.sh` | 6 passed, 0 failed |
| the `shellcheck` step of `lint.yml` (10 files) | **exit 1**: SC2016 (info) at `dev/tests/rulings.test.sh:325` |

Each of `lint-skills`, `check-catalog`, `verify-compat`, `hooks.test.sh` and `rulings.test.sh` runs inside `release-checks`.

Tools present: bash 5.3.20, `/bin/bash` 3.2.57, jq, rg, shellcheck 0.12.0, uv 0.14.0, uv-managed Python 3.10 to 3.15, `/usr/bin/python3` 3.9.6, rustc and cargo 1.100.1, node, npm, claude 2.1.357, gh (reads work), git. `VERIFY_COMPAT_TODAY` and `LINT_SKILLS_TODAY` set the date for the two date-driven checks.

### CLI and plugin entry points

- `claude plugin validate <scratch>/clone`: exit 0. Warnings: root `CLAUDE.md` is not loaded as context, `ICON_MISSING`, hosts not declared.
- Hook: `env CLAUDE_PLUGIN_ROOT=<scratch>/clone sh -c 'python3 -I "${CLAUDE_PLUGIN_ROOT}/hooks/inject_doctrine.py"'` prints 497 bytes, the size of `doctrine.txt`. With `STRUNK_NO_DOCTRINE=1` it prints 0. `/usr/bin/python3` 3.9.6 also prints 497.
- **Headless model runs work** (they did not on 2026-12-13). From `<scratch>/session`:

  ```bash
  claude -p "<prompt>" --model haiku --plugin-dir <scratch>/clone --setting-sources project --strict-mcp-config --no-session-persistence --output-format stream-json --verbose --include-hook-events > <log>.jsonl 2> <log>.err
  ```

  Exit 0, cost about $0.002 per short turn. `init` lists `strunk@inline` 0.3.0 and 15 `strunk:` skills, and `SessionStart:startup` succeeds with 497 bytes.
- **Skill triggering can be observed.** Add `--allowedTools Skill --tools Skill`. A `grep -c` under `set -e` prompt that said "Load any relevant skill first" called `strunk:shell-patterns`. Unprompted triggering was not probed.

### Release path

- `dev/bin/release [patch|minor|major]` runs `git pull --ff-only` in `../claude-plugins`, then execs `../claude-plugins/scripts/release-plugin` (present, executable).
- `release-plugin` commits with `git add -A`, tags, pushes both repos and calls `gh release create`. Never run it in the target or against the real sibling.
- A rehearsal needs bare scratch origins for both repos, work copies cloned from them, and a stub `gh` first on `PATH`. **Not attempted in this recon.** On 2026-12-13 the local warden gate held `dev/bin/release` as "needs review". If it does again, do not rephrase the command; report release execution as `unverified`.

### Remote and CI

- Remote `master` is `b2b5ae9`. Local HEAD is 116 commits ahead. Tag `v0.3.0` is on the remote.
- `lint` and `CodeQL` are active on GitHub. The last `lint` run (at `b2b5ae9`, 2026-12-22) succeeded. CI has never run the current HEAD.

### Not present

- Browser surface: no tracked html, svelte, js, ts or css files and no `package.json`. (Playwright browsers are cached on this machine, but there is nothing to point them at.)
- Database: no `.sql` files and no code that opens a store.
- Server: none. `localhost:3000` is example text in `skills/e2e-testing/SKILL.md`.

### Leads seen during recon (not triaged)

- **The CI `shellcheck` step fails on local HEAD** (line added by `562769f`). `release-checks` does not run shellcheck, so a release would pass locally and push a commit that CI rejects. Linux shellcheck was not run.
- 58 non-docs commits since `v0.3.0` change `skills/` and `hooks/` and are not released or pushed (see invariant 7 in `AGENTS.md`).
- The central `buvis/claude-plugins` entry has the older description ("Code-craft skills ... disciplined testing"). This repo says "Opinionated code-craft rulings ... doctrine".
- No `facts checked` stamp and no probe in `rulings.test.sh` was seen for the Rust skills (invariant 1).

## Per-specialist strategy

| Specialist | Verdict | Tactics or reason |
|---|---|---|
| walter (journeys) | **armed** | See below |
| heidi (integration, db) | **armed** (integration only, no db) | See below |
| judy (UX, browser) | **unarmed** | No browser surface: no tracked web files, no `package.json`, no server. |
| wendy (release truth) | **armed** | See below |
| peggy (performance) | **unarmed** | The only runtime code on a user path is the hook: median 14.0 ms, max 16.5 ms over 20 runs, against a 5 s timeout, injecting 497 bytes (limit 600). No server, data path or bundle to load. |
| trudy (runtime security) | **armed** | See below |

### walter

1. Install journey: `claude plugin validate`, then the headless load. Compare the 15 listed skills with the README table. Check the hook event.
2. Opt-out journey: repeat the load with `STRUNK_NO_DOCTRINE=1`; expect empty hook output.
3. Skill journeys under a model (now possible): for each of the changed skills (`shell-patterns`, `harvest-debt`, `python-patterns`, `rust-*`, `web-*`), send the README trigger phrase with and without a "load a skill" hint, and record which `Skill` call happens. Haiku, one turn each. One sample is not a rate; say how many runs.
4. `harvest-debt` journey: build fixtures under scratch with `strunk:` and `ponytail:` markers in `#`, `//`, `/* */`, `<!-- -->`, `--`, line-start and hidden directories. Run the `rg` command from `skills/harvest-debt/SKILL.md` and compare with what the skill and README promise.
5. `shell-patterns` journey: follow each ruling and remedy literally in scripts under both bash 5.3 and `/bin/bash` 3.2.
6. Rust journey: compile the claims in `rust-patterns` and `rust-testing` in a scratch cargo project (`CARGO_HOME` and target dir under scratch; offline unless a crate is needed).
7. Maintainer journey: run the test table. Run `/bin/bash dev/bin/lint-skills` and `dev/bin/release-checks` from another cwd. Compare the README prerequisites with what the run needs.

### heidi

1. Hook contract: run the hook command with a plugin root that contains spaces, from an unrelated cwd, and with `doctrine.txt` removed in a scratch copy (must exit 0).
2. Gate agreement: list what `lint.yml` checks and `release-checks` does not (shellcheck, the four `*.test.sh` regression suites). Feed both the same bad fixtures and report where they disagree. Start with the SC2016 lead.
3. Compat chain: run `dev/bin/verify_compat_probes.py --check-table-only` (read the script for its arguments) against mutated table copies in scratch. Look for table rows that no assertion covers.
4. Date gates: run `verify-compat` with `VERIFY_COMPAT_TODAY` and `lint-skills` with `LINT_SKILLS_TODAY` on the boundary days. The weekly cron relies on them.
5. Release contract: compare `dev/bin/release` and `release-checks` with `release-plugin` (read only). Compare both marketplace entries with `jq '.plugins[] | select(.name=="strunk")'`.
6. Report Linux behaviour as `mocked`.

### wendy

1. `git --git-dir=<scratch>/clone/.git log --oneline v0.3.0..HEAD -- . ':(exclude)docs/dev/project-management'` (58 commits). Check each `[Unreleased]` claim against `git diff v0.3.0..HEAD`, and each user-visible change against the changelog.
2. Execute the claims: the gate, the hook with and without the opt-out, `wc -c hooks/doctrine.txt`.
3. Check each status in `docs/invariants.md` by running it, and the README claims against frontmatter and both marketplace files.
4. Released state, read only: `git ls-remote origin`, `gh run list -R buvis/claude-strunk`, `gh release list -R buvis/claude-strunk`. Never dispatch a workflow.
5. Compare `v0.3.0` with HEAD through `git archive v0.3.0 | tar -x -C <scratch>/v030`.

### trudy

Attack surface: a hook that runs `python3 -I` at every session start, maintainer scripts that execute repo and sibling-repo code, one CI workflow (also on `pull_request`), and skill text that steers a model's commands.

1. Hook: run it with a hostile cwd (planted `os.py`, `pathlib.py`), a hostile `PYTHONPATH`, a plugin root with spaces and shell metacharacters, and `doctrine.txt` replaced by a symlink, a FIFO or a huge file in a scratch copy.
2. `dev/bin/lint-skills <scratch>/hostile-skills` and `dev/bin/check-catalog` on a hostile clone: names and reference paths with spaces, newlines, leading dashes, glob characters and `../`. `check-catalog` runs through `uv run --script`; check what a hostile repo can make it load.
3. Release trust boundary (read, do not run): `dev/bin/release` pulls and then execs a sibling script; `release-plugin` uses `git add -A`.
4. CI: read `.github/workflows/lint.yml` for tag-pinned actions, token permissions and `pull_request` execution of repo scripts.
5. Skills: review command-bearing text (`harvest-debt` reads untrusted comments into model context, `shell-patterns` remedies delete and exit, `web-security` CSP example, `apply-design-system`). A hostile comment fixture can now be fed to a headless model run; give it no tools beyond `Read`, `Skill` and a scratch cwd, or no write tools at all.
6. No live targets. Nothing here listens on a port.

## Mocking strategy

| External | State | Mock |
|---|---|---|
| Anthropic model turn | **Reachable** (haiku, this session's login) | None. Model results are `verified` for the runs made only. If auth fails, hand-followed skill steps are `mocked`. |
| GitHub push and release (`release-plugin`) | Must not be reached | Bare clones of both repos under scratch as origins, plus a stub `gh`. Report `mocked`. |
| GitHub Actions `ubuntu-latest` | Not run for HEAD | Run the workflow steps locally. Report `mocked`. |
| `/plugin marketplace add` and install from `buvis/claude-plugins` | Not attempted (would change installed plugins) | `--plugin-dir` load of the scratch clone. Report install as `mocked`. |

PyPI is reached through `uv` (pytest, pytest-asyncio, ruff, typing_extensions), so it needs no mock.

## Authoring assignments

- Surface: probes for Rust rulings that lack one, and any shell or `harvest-debt` defect the lanes confirm.
- Runner: plain bash tests in `dev/tests/` (`rulings.test.sh`, `hooks.test.sh`), run by `dev/bin/release-checks`. A rulings probe that needs `rustc` adds that prerequisite to the gate and the README.
- The master authors on a branch after the lanes report. Lanes put proposed tests in the finding's `fix` field.

## Pins and vetoes

Authorization: not asserted

## Freshness stamp

- Last recon: 2026-12-24
- Target HEAD: d504ed12ad330d007495550a54c5d20de10a08e5
