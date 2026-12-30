# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **strunk**: PreToolUse delivers mapped skill guidance once per session and agent, on Python 3.9 and later; opt out with `STRUNK_NO_DELIVERY=1`.
- **shell-patterns**: new skill with rulings for shell scripts (pipefail traps, temporary files, quoting, bash 3.2 on macOS)

### Fixed

- **python-patterns**: clarified when Python can load a hyphenated module and when `__slots__` blocks new attributes. The Ruff command now requests import sorting even when the project selects only `F` rules.
- **shell-patterns**: the EXIT trap preserves the final command's status. The computed early-exit example reads the status before marking the script finished, so an unset status fails on Bash 3.2. Scripts that need temporary storage install the trap after `mktemp -d` succeeds and clean up only the directory they created.
- **python-testing**: corrected the async-test ruling - an unmarked `async def` test does not run under pytest 8.4+ (it fails rather than being silently not collected) and the `--strict-markers` ruling now names the `PytestUnknownMarkWarning` it prevents.
- **python-patterns**: dropped the Python 3.9 caveat on `X | Y` typing (3.9 is past its end of life).
- **rust-testing**: dropped the blanket coverage target in favor of reading uncovered lines and gating by crate criticality.
- **rust-patterns**: fixed the `.with_context` example - the format string now compiles for a `Path` argument.
- **e2e-testing**: fixed the page object example to start the response wait before the triggering action, closing a race; "supplements unit tests" replaces a stray coverage-target mention; the config example now covers Firefox and WebKit, matching the stated cross-browser minimum.
- **web-patterns**: resolved the Svelte conflict with `frontend-patterns` by deferring to it; `Stores`/`stores/` renamed to `Shared state`/`state/`; slots ruling now allows snippets; server state now points to the framework's loader before a client-fetch library; the compositor-friendly animation row no longer calls `clip-path`/`filter` unconditionally compositor-only.
- **apply-design-system**: spacing step now states the rem value (`0.25rem`/`0.5rem`) alongside the px reference, matching `web-patterns`' rem-first sizing rule.
- **web-performance**: named why the FCP target is stricter than Google's own "good" line; the hero-font preload ruling now states the required `crossorigin` attribute.
- **frontend-patterns**: the shared-state ruling now names where runes compile and warns that a module-level rune instance is shared across requests under SSR.
- **web-security**: the CSP ruling no longer demands a per-request nonce on pages that cannot make one (static/prerendered use hashes); the example policy adds `frame-ancestors 'none'` and `form-action 'self'`; the SRI note states the required `crossorigin="anonymous"`; HSTS no longer ships `preload` by default; added a session-cookie ruling (`Secure; HttpOnly; SameSite`).
- **e2e-testing**: the CI artifact upload now sets a 7-day retention, since traces and videos can hold cookies and typed credentials.
- **harvest-debt**: the scan pattern now also matches a marker at the start of an indented line (e.g. inside a docstring) and a marker preceded by other text inside a `#`/`//`/`/*`/`--` comment; fixed the `git blame` example to include the file argument.
- **harvest-debt**: the scan finds markers on docstring openers and block comment continuations, plus compact and wrapped comments. The ledger excludes header prose, quoted examples and YAML settings.
- **review-overengineering**, **audit-overengineering**: both skills now state the never-delete safety limit in their own text instead of relying only on the SessionStart doctrine hook; `audit-overengineering` also states the smoke-test exception.
- **readme**: now says where to set `STRUNK_NO_DOCTRINE=1`, that the doctrine hook needs `python3` on PATH, and that an update from 0.2.x adds the hook.

### Changed

- **python-patterns**: the toolchain ruling now names `ruff` alone for formatting, import sorting and linting, in place of `black`, `isort` and `ruff`. Use `ruff check --extend-select I --fix` to sort imports.
- **python-patterns**: removed lines that restate a model's default (the PEP 8 case list, the resources and generators paragraph) and the bare-except trap, which `ruff check` reports with no config.
- **rust-patterns**: removed the naming table and the `let mut` bullet, which the compiler warns on by default; the module layout ruling now sits under "Module layout" and no longer requires `mod.rs`.
- **rust-testing**: removed the list of `cargo test` commands.
- **web-performance**: removed the closing checklist.
- **harvest-debt**: removed the unused "normal mode" revert phrase and the ponytail port-history note.
- **review-overengineering**, **audit-overengineering**: removed the unused "normal mode" revert phrases.
- **readme**: added a Credits section naming the ponytail plugin and its license as the source of the doctrine and the three over-engineering skills.
- **plugin.json**, **marketplace.json**: the plugin descriptions now name the build-minimalism doctrine.

## [0.3.0] - 2026-12-14

### Added

- **release**: new `dev/bin/lint-skills` validates every skill's frontmatter (opened, closed, name, description), the exact file name `SKILL.md`, heading hierarchy, and reference links; wired into the release preflight so a broken skill aborts a release before it ships.
- **release**: new `dev/bin/verify-compat` probes the version claims of the `check-python-compat` table on Python 3.11 to 3.15 and cross-checks them against the table; wired into the release preflight. The preflight also checks that `plugin.json` and `marketplace.json` parse and agree on version. A release now needs `jq` and `uv` on PATH.
- **ci**: every push to master and every pull request now runs the release preflight (`dev/bin/release-checks`) and the regression tests, so a broken skill, a drifted manifest or a wrong compat claim turns the run red even outside a release.
- **strunk**: SessionStart hook injects a <= 600-byte build-minimalism
  doctrine (the ladder, YAGNI, deletion-over-addition, `strunk:` shortcut
  markers) into every session. Opt out with `STRUNK_NO_DOCTRINE=1`. The hook
  runs Python in isolated mode, so it imports nothing from the working
  directory.
- **strunk**: `review-overengineering`, `audit-overengineering`, and
  `harvest-debt` skills - over-engineering review, whole-repo audit, and
  shortcut-marker ledger (matches both `strunk:` and legacy `ponytail:`
  markers in `#`, `//`, `/*`, `<!--` and `--` comments, hidden directories
  included). Ported from the ponytail plugin; intensity levels (lite/full/
  ultra) are dropped - the doctrine runs at one fixed level.

### Fixed

- **CHANGELOG**: corrected the v0.2.0 note on where the language rulings live — the `~/.claude/rules/{python,rust,web}/` tree they were absorbed from was removed on 2026-07-17, so the strunk skills are the rulings' one home.
- **README**: stopped promising the skills "auto-trigger from file extensions" — skills are model-invoked and firing is not guaranteed; softened to describe trigger phrases honestly.
- **README**: the skill table's file-edit extension lists now match each skill's frontmatter (`web-patterns`, `web-security`, `web-performance`, `apply-design-system`), and the `rust-patterns` and `python-testing` rows no longer list phrases that the skills do not declare. The rows still abbreviate the keyword triggers; the frontmatter is authoritative.
- **web-security**: the example CSP no longer allowlists a shared CDN host in `script-src` (it let any file on that CDN run); it uses the nonce with `'strict-dynamic'`, and the skill says to give CDN scripts the nonce and an SRI hash.
- **web-security**, **web-performance**: added a file-edit trigger (`.css`/`.svelte`/`.ts`/`.tsx`/`.jsx`/`.html`/`.vue`) — previously fired only on explicit acronyms, unlike the path-scoped rules they absorbed.
- **apply-design-system**: replaced the vague "frontend file edits" trigger with an explicit extension list, and restored the mode keywords ("design tokens", "UI scoring") the char cap had squeezed out.
- **rust-patterns**: restored three rulings thinned in migration — never clone to satisfy the borrow checker without understanding the root cause; reserve `unwrap()`/`expect()` for tests and truly unreachable states; iterator chains for transformations, loops for complex control flow.
- **check-python-compat**: removed four wrong claims about the old 3.10 floor: the `isinstance(list[int], type)` version boundary, the `tomllib`/`tomli` quick-fix snippet (a `SyntaxError` as written), the int-string digit limit, and `LiteralString`. All four left the table and SKILL.md with the floor raise below.
- **check-python-compat**: corrected compat-table entries that were wrong on the 3.11 floor or wrong in fact. `shutil.rmtree(onexc=)`, `calendar.JANUARY` and `sys.last_exc` are marked 3.12+ only; `datetime.fromtimestamp` shows its timestamp argument; the f-string quote-reuse example now is one that fails on 3.11; `sqlite3.version` and `importlib.abc.ResourceReader` are deprecated since 3.12, not 3.13; `ctypes.SetPointerType` was not a no-op, and its row now gives the documented incomplete-type pattern; `tarfile` `filter='data'` needs 3.11.4; the `pkgutil.ImpImporter`, `locale.resetlocale` and `frozendict` alternatives keep the original behavior; the `unittest` row names both removed alias families. Added the removed `importlib.abc.Finder` (3.12), `unittest.findTestCases` and `unittest.getTestCaseNames` (3.13), `urllib.request.FancyURLopener` (3.14) and the `sre_*` modules (3.15).

### Changed

- **web-patterns**: added `.jsx` to the trigger extension list — every source `rules/web/*.md` globbed `**/*.jsx`, so a plain-JSX React repo now has a successor lane.
- **plugin.json**, **marketplace.json**: description now says "Python, Rust, and the web" instead of "Python, Rust, and Svelte", reflecting the v0.2.0 web lane.
- **python-testing**: collapsed the three overlapping Config bullets on `--strict-markers` and marker registration into two.
- **check-python-compat**: raised the compat table's floor from the expired Python 3.10 to 3.11 (EOL October 2027) and extended coverage through 3.15, with new "Added in 3.13" and "Added in 3.15" sections and longer removed-API lists for 3.12–3.15.

## [0.2.0] - 2026-07-13

### Added

- **web-patterns**: the framework-agnostic web lane strunk was missing. CSS units (never px for sizing), design tokens as custom properties, compositor-only animation, semantic HTML, component composition, state management, and data fetching. Fires on `.css`/`.svelte`/`.ts`/`.tsx`/`.html`/`.vue` edits — the ground `frontend-patterns` (Svelte-only) never covered.
- **web-security**: nonce-based CSP, security headers, XSS, third-party scripts and SRI, form CSRF and rate limiting.
- **web-performance**: Core Web Vitals targets, bundle budgets, loading strategy, image and font rules.

### Changed

- **python-patterns**, **python-testing**, **rust-patterns**, **rust-testing**, **e2e-testing**, **apply-design-system**, **frontend-patterns**: absorbed the language guidance also carried in the `~/.claude/rules/{python,rust,web}/` tree, so strunk now ships a released, portable copy of the rulings. That rules tree was removed on 2026-07-17; the strunk skills are now the rulings' one home. New ground includes the Python toolchain and security rulings, the Rust naming table, module layout, `&str`/`&[T]` parameter and `Send + Sync` repository rulings, the cargo command reference, the macOS/maturin codesign trap, the "what to test, in priority order" list, and the design quality gate (4 of 10 required qualities). `apply-design-system` and `e2e-testing` gained triggers so the absorbed lanes are reachable.

## [0.1.4] - 2026-07-13

### Changed

- **apply-design-system**: rewrote into the rulings house style to match the other skills, and fixed three defects: the skipped heading level between modes, the false `/apply-design-system` slash-command instruction, and the hard browser-MCP dependency in competitor research (now optional, with a codebase-only fallback).
- **check-python-compat**: extended the compatibility reference through Python 3.14 (was 3.10-3.13) and added a freshness stamp, so a reader can tell at a glance whether it covers the current Python.

## [0.1.3] - 2026-05-31

### Changed

- Collapsed every skill to a single opinionated file. Reference folders that re-taught Python/Rust/Svelte basics the model already knows are gone; what remains is the rulings that override a default or flag a real trap. `check-python-compat` keeps its compatibility table.
- **e2e-testing**: trimmed to the durable Playwright core (POM, config defaults, flaky-test strategy) and removed app-specific Web3/wallet and financial-trade examples that didn't belong in a general skill.

### Fixed

- Fact-checked every ruling against current docs and corrected the confirmed errors: `page.click()` does auto-wait (the prior text claimed it didn't); `criterion::black_box` is deprecated in favor of `std::hint::black_box`; a bare `raise New()` still chains the traceback implicitly; the `X | Y` 3.9 fallback caveat; `thiserror`/`anyhow` is not a hard library-vs-app split. Switched Playwright selectors to `getByTestId()`, added the pytest-asyncio `strict`-mode gotcha, and fixed the `check-python-compat` scope (3.10–3.13) and a mislabeled removed-modules row.

## [0.1.2] - 2026-05-11

### Added

- **python-patterns**: PEP 8 naming-convention table (modules, classes, functions, constants) with an explicit rule that `.py` files must use snake_case, never kebab-case (kebab-cased modules are not importable).

## [0.1.1] - 2026-05-11

### Added

- `apply-design-system` — framework-agnostic visual-craft skill with three modes: generate design tokens from existing code + competitor research, score UI 0-10 across ten dimensions (color, typography, spacing, responsiveness, accessibility, polish, ...), and detect generic AI-design patterns (gratuitous gradients, purple-to-blue defaults, purposeless glass morphism). Pairs with `frontend-patterns`: one shapes the code, the other shapes what you see.

## [0.1.0] - 2026-05-11

### Added

- Initial release with seven code-craft skills:
  - `python-patterns` — pythonic idioms, PEP 8, error handling, concurrency, type hints, decorators, data modeling, project structure
  - `python-testing` — pytest, fixtures, parametrize, mocking, async testing, configuration
  - `rust-patterns` — ownership, error handling, traits & generics, iterators & concurrency, enums & matching, unsafe & modules
  - `rust-testing` — unit, integration, async, parameterized, property-based, mocking, benchmarks, doc tests, coverage
  - `frontend-patterns` — Svelte 5 / SvelteKit runes, reactivity, data loading, forms & accessibility, animations, performance
  - `e2e-testing` — Playwright Page Object Model, configuration, CI/CD, artifacts, flaky test strategies
  - `check-python-compat` — Python 3.10+ version-compatibility audit with reference table
- Each skill includes a `references/` folder of topic-specific deep dives loaded on demand.
