---
design: skip
default_model: sonnet
model_tier_rationale: transcription - each edit carries its exact final text, and each acceptance is a command
---

# Fix the web rulings that conflict or are unsafe when followed to the letter

Source: `docs/dev/project-management/audit-results/evolution-assessment-2026-12-22.md`, findings M1, M3, L1 and L5.

## Problem

On one Svelte file edit, two skills give opposite rulings. `skills/web-patterns/SKILL.md:39` recommends slots, and `skills/frontend-patterns/SKILL.md:24` says snippets replace slots. `skills/web-patterns/SKILL.md:28` and `skills/web-patterns/SKILL.md:31` prescribe stores, and `skills/frontend-patterns/SKILL.md:23` prefers state classes. `skills/web-patterns/SKILL.md:46` sends server state to client libraries, and `skills/frontend-patterns/SKILL.md:29` says server load functions. The security skill has rulings that are unsafe to the letter: `skills/web-security/SKILL.md:32` ships the HSTS preload flag by default, which is slow to undo; `skills/web-security/SKILL.md:12` demands a per-request nonce always, which a static page cannot make; the example policy at `skills/web-security/SKILL.md:15-25` has no framing or form-target directive; and the skill has no cookie ruling although "csrf" is one of its triggers.

## Solution

Apply the exact edits below. Add text checks to the ruling test file of PRD 00016, so each corrected line has a regression check.

## Requirements

### Must have

Each "New" block is the full final text of the line.

- `skills/web-patterns/SKILL.md` line 10. New:

  ```text
  > Svelte 5 / SvelteKit specifics live in `frontend-patterns`, and for Svelte it wins where the two differ; tokens, visual audits and slop checks in `apply-design-system`; Core Web Vitals and budgets in `web-performance`; CSP, headers and cookies in `web-security`.
  ```

- `skills/web-patterns/SKILL.md` line 18, second cell. New cell text:

  ```text
  `transform` and `opacity`; `filter` and `clip-path` sparingly (they skip layout but are not always compositor-only). Never animate `width`, `height`, `top`, `left`, `margin`, `padding`, `border`, `font-size` — they hit layout.
  ```

- `skills/web-patterns/SKILL.md` line 28: `stores/` becomes `state/`.
- `skills/web-patterns/SKILL.md` line 31: `Stores: camelCase` becomes `Shared state: camelCase`.
- `skills/web-patterns/SKILL.md` line 39: `**Render props / slots**` becomes `**Render props, slots or snippets**`.
- `skills/web-patterns/SKILL.md` line 46. New:

  ```text
  | Server state | the framework's loader first (SvelteKit `load`, route loaders); TanStack Query or SWR for data that the client fetches |
  ```

- `skills/apply-design-system/SKILL.md` line 15: `Spacing on a 4px/8px step` becomes `Spacing on a 0.25rem/0.5rem step (4px/8px at a 16px base)`.
- `skills/web-performance/SKILL.md` line 17. New: `| FCP | < 1.5s (stricter than the 1.8s "good" line of Google, on purpose) |`
- `skills/web-performance/SKILL.md` line 31. New: `2. Preload the hero image and the primary font — nothing else. A font preload needs the `crossorigin` attribute, or the browser fetches the font twice.`
- `skills/frontend-patterns/SKILL.md` line 23: append `Runes compile only in `.svelte`, `.svelte.ts` and `.svelte.js` files. A module-level instance is shared across requests under SSR: create per-request state in a component or pass it through context.`
- `skills/web-security/SKILL.md` line 12. New:

  ```text
  Always ship a production CSP with no `'unsafe-inline'` for scripts. Dynamic pages: a **per-request nonce**. Static or prerendered pages cannot make one, so use hashes (SvelteKit: `kit.csp` in mode `auto` picks the right one). A nonce that is fixed or cached protects nothing.
  ```

- `skills/web-security/SKILL.md`, the policy block: after the `base-uri 'self';` line add the two lines `  frame-ancestors 'none';` and `  form-action 'self';`.
- `skills/web-security/SKILL.md` line 27: append `An SRI hash needs `crossorigin="anonymous"` on the tag, or the browser blocks the script.`
- `skills/web-security/SKILL.md` line 32. New: `Strict-Transport-Security: max-age=31536000; includeSubDomains`. After the closing fence of the headers block add the paragraph: `Add `preload` to HSTS only as a deliberate decision: it needs every subdomain on HTTPS and is slow to undo.`
- `skills/web-security/SKILL.md`, the Forms paragraph: append `Session cookies: `Secure; HttpOnly; SameSite=Lax` (or `Strict`).`
- `skills/e2e-testing/SKILL.md`, the CI block: the `with:` line becomes `with: { name: playwright-report, path: playwright-report/, retention-days: 7 }`. After the closing fence add: `Traces and videos can hold cookies and typed credentials, and anyone can download the artifacts of a public repo. Keep the retention short.`
- `dev/tests/rulings.test.sh` gains text checks with `rg -F`: `frame-ancestors 'none'`, `form-action 'self'`, `SameSite=Lax` and `only as a deliberate decision` are present in `skills/web-security/SKILL.md`; `includeSubDomains; preload` is absent; `for Svelte it wins where the two differ` is present in `skills/web-patterns/SKILL.md`.
- `CHANGELOG.md` gains one "Fixed" entry for each changed skill under `[Unreleased]`, in the same commit as the skill change.

### Nice to have

- None.

## Implementation

### Module: web skills
- **Location**: `skills/web-patterns/SKILL.md`, `skills/web-security/SKILL.md`, `skills/web-performance/SKILL.md`, `skills/apply-design-system/SKILL.md`, `skills/frontend-patterns/SKILL.md`, `skills/e2e-testing/SKILL.md`
- **Responsibility**: The rulings. Only the lines named above change.
- **Exports**: none.

### Module: ruling probes
- **Location**: `dev/tests/rulings.test.sh`
- **Responsibility**: Text checks that bind the corrected rulings.
- **Exports**: Script `dev/tests/rulings.test.sh` (created by PRD 00016).

### Module: changelog
- **Location**: `CHANGELOG.md`
- **Responsibility**: User-visible record of the corrected rulings.
- **Exports**: none.

### Dependencies
- ruling probes: Depends on PRD 00016, which creates the file. Premise: `dev/tests/rulings.test.sh` exists. If it does not, stop and report.
- web skills: Depends on [ruling probes].
- changelog: Depends on [web skills].

## Tasks

### Phase 0: Foundation
- [ ] Premise check, then add the six text checks to `dev/tests/rulings.test.sh` - Acceptance: against the unchanged skills the script exits non-zero and names the six new checks as failed.

### Phase 1: Core
- [ ] Apply the six edits to `skills/web-patterns/SKILL.md` and the one edit to `skills/apply-design-system/SKILL.md` (depends on: Phase 0) - Acceptance: `rg -c "TanStack Query, SWR, tRPC|Stores: camelCase|4px/8px step" skills/web-patterns/SKILL.md skills/apply-design-system/SKILL.md` finds nothing.
- [ ] Apply the two edits to `skills/web-performance/SKILL.md` and the one edit to `skills/frontend-patterns/SKILL.md` - Acceptance: `rg -c "crossorigin" skills/web-performance/SKILL.md` prints 1; `rg -c "shared across requests under SSR" skills/frontend-patterns/SKILL.md` prints 1.
- [ ] Apply the five edits to `skills/web-security/SKILL.md` and the edit to `skills/e2e-testing/SKILL.md` - Acceptance: `dev/tests/rulings.test.sh` exits 0; `rg -c "retention-days: 7" skills/e2e-testing/SKILL.md` prints 1; `dev/bin/lint-skills` exits 0.
- Each of the three skill tasks above adds the `CHANGELOG.md` entries of its skills in its own commit - Acceptance at the end of the phase: `rg -n "web-patterns|web-security|web-performance|frontend-patterns|apply-design-system|e2e-testing" CHANGELOG.md` shows six new lines above the `## [0.3.0]` heading.

## Success Criteria

- `dev/tests/rulings.test.sh` and `dev/bin/release-checks` exit 0.
- No ruling of `web-patterns` contradicts `frontend-patterns` on slots, stores or server state.
- The release is not part of this PRD. A person runs `dev/bin/release patch` after PRDs 00016 and 00017.
