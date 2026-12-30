# Strunk

[![GitHub license](https://img.shields.io/github/license/buvis/claude-strunk)](https://github.com/buvis/claude-strunk/blob/master/LICENSE)

> "Vigorous writing is concise." — *The Elements of Style*

Code-craft skills for [Claude Code](https://claude.ai/code). Idiomatic patterns and disciplined testing for Python, Rust, and the web. Opinionated about style the same way Strunk & White was opinionated about prose. It also injects a short build-minimalism doctrine into every session.

## What's inside

| Skill | When it fires |
|-------|---------------|
| `python-patterns` | Editing Python; "pythonic", "PEP 8", "python best practices" |
| `python-testing` | "pytest", "python test", "conftest", "parametrize", "pytest fixture", "python mock" |
| `rust-patterns` | Editing Rust; "idiomatic rust", "cargo audit", "unsafe", "maturin" |
| `rust-testing` | "cargo test", "rust test", "#[test]", "proptest", "mockall" |
| `shell-patterns` | Editing `.sh`/`.bash`; "bash", "shell script", "shellcheck", "set -e" |
| `frontend-patterns` | Editing `.svelte`; "svelte", "sveltekit", "runes" |
| `web-patterns` | Editing `.css`/`.svelte`/`.ts`/`.tsx`/`.jsx`/`.html`/`.vue`; "css units", "component composition", "url state" — the framework-agnostic web lane |
| `web-security` | Editing `.css`/`.svelte`/`.ts`/`.tsx`/`.jsx`/`.html`/`.vue`; "csp", "xss", "security headers", "sri", "csrf" |
| `web-performance` | Editing `.css`/`.svelte`/`.ts`/`.tsx`/`.jsx`/`.html`/`.vue`; "core web vitals", "lighthouse", "bundle size", "LCP", "CLS" |
| `e2e-testing` | "playwright", "e2e test", "visual regression" |
| `check-python-compat` | "check python compat", "python 3.11 compatible" |
| `apply-design-system` | Editing `.css`/`.svelte`/`.ts`/`.tsx`/`.jsx`/`.html`/`.vue`; "design system", "visual audit", "slop check" — framework-agnostic counterpart to `frontend-patterns` |
| `review-overengineering` | "review for over-engineering", "what can we delete", "is this over-engineered" |
| `audit-overengineering` | "audit this codebase", "audit for over-engineering", "what can I delete from this repo", "find bloat" |
| `harvest-debt` | "harvest debt", "what did strunk defer", "list the shortcuts", "debt ledger" |

Each skill is one tight file: an opinion table plus the handful of rules that override a model default or flag a real trap. No textbook restatement of things Claude already does. (`check-python-compat` keeps a version-compatibility reference table, the one place a lookup table earns its keep.)

A SessionStart hook also injects a build-minimalism doctrine (the ladder, YAGNI, deletion-over-addition, `strunk:` shortcut markers) into every session. Opt out with `STRUNK_NO_DOCTRINE=1`. Set it in the `env` block of your Claude Code `settings.json`, or export it in the shell that starts Claude Code. The hook needs `python3` on PATH; without it Claude Code reports a hook error at session start and injects nothing.

A PreToolUse hook also delivers file-type guidance by default on `Read`, `Edit`, `Write` and `MultiEdit`: `.py`/`.pyi` get Python, `.rs` gets Rust, `.sh`/`.bash` gets shell, `.svelte` gets Svelte and web, and `.css`/`.html`/`.vue` get web guidance. Test paths also get their matching testing skill. Each agent pays the context cost of each skill body once per session. This is separate from the model-invoked skill description triggers. Set `STRUNK_NO_DELIVERY=1` to turn off file-type delivery. This hook also needs `python3` on PATH; without it Claude Code reports a hook error on each of those tool calls and delivers nothing.

## Install

```
/plugin marketplace add buvis/claude-plugins
/plugin install strunk@buvis-plugins
```

Restart Claude Code. Skills are model-invoked from the trigger phrases and file-edit cues in each skill's description — firing isn't guaranteed, so invoke a skill by name if it doesn't trigger on its own.

### Update

```
/plugin update strunk@buvis-plugins
```

Updating from 0.2.x adds the doctrine hook: every session then starts with the doctrine text unless you opt out.

### Alternative: install directly from this repo

```
/plugin marketplace add buvis/claude-strunk
/plugin install strunk@claude-strunk
```

## Why "Strunk"

[*The Elements of Style*](https://en.wikipedia.org/wiki/The_Elements_of_Style) is a 100-page book of writing rules that has shaped American prose for a century. Its premise: clarity is a moral stance, not a stylistic one. Same energy for code. The skills here don't trail off into "consider the context" or "it depends" - they pick a side and tell you which one.

If you've never read it, the irony is intentional.

## Releasing

`dev/bin/release [patch|minor|major]` is a thin shim. The shared release
script lives in the central marketplace repo,
[buvis/claude-plugins](https://github.com/buvis/claude-plugins), and every
release also bumps this plugin's entry there. Developing this plugin
therefore needs that repo cloned beside this one:

```bash
git clone git@github.com:buvis/claude-plugins.git ../claude-plugins
```

Repo-specific pre-release checks live in `dev/bin/release-checks`; CI runs
the same script. They need `jq`, `python3`, `rg`
([ripgrep](https://github.com/BurntSushi/ripgrep)) and
[`uv`](https://docs.astral.sh/uv/): the manifest, skill-lint and catalog
checks run, the hook and ruling tests run, and the compat-table probes run on
Python 3.11 to 3.15. `uv` downloads those interpreters on first use.

## Credits

The doctrine and the `review-overengineering`, `audit-overengineering`, and
`harvest-debt` skills are adapted from the
[ponytail](https://github.com/DietrichGebert/ponytail) plugin by Dietrich
Gebert, MIT licensed.

## License

MIT
