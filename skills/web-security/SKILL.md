---
name: web-security
description: Use when writing or reviewing web security - CSP, XSS, security headers, third-party scripts, and form abuse. Triggers on .css/.svelte/.ts/.tsx/.jsx/.html/.vue file edits, "csp", "xss", "security headers", "sri", "csrf", "web security".
---

# Web Security

Pick a side. These are the rulings, not a tutorial.

## Content Security Policy

Always ship a production CSP with no `'unsafe-inline'` for scripts. Dynamic pages: a **per-request nonce**. Static or prerendered pages cannot make one, so use hashes (SvelteKit: `kit.csp` in mode `auto` picks the right one). A nonce that is fixed or cached protects nothing.

```text
Content-Security-Policy:
  default-src 'self';
  script-src 'self' 'nonce-{RANDOM}' 'strict-dynamic';
  style-src 'self' 'unsafe-inline' https://fonts.googleapis.com;
  img-src 'self' data: https:;
  font-src 'self' https://fonts.gstatic.com;
  connect-src 'self' https://*.example.com;
  frame-src 'none';
  object-src 'none';
  base-uri 'self';
  frame-ancestors 'none';
  form-action 'self';
```

Adjust the origins to the project. **Do not cargo-cult this block unchanged.** With `'strict-dynamic'`, browsers ignore `'self'` and host entries in `script-src` (they stay only as a fallback for old browsers), so every `<script>` in the HTML needs the nonce. Never allowlist a shared CDN host (`cdn.jsdelivr.net`, `unpkg.com`) in `script-src`: it lets any file on that CDN run. Give the CDN `<script>` tag the nonce and an SRI hash instead. An SRI hash needs `crossorigin="anonymous"` on the tag, or the browser blocks the script.

## Headers

```text
Strict-Transport-Security: max-age=31536000; includeSubDomains
X-Content-Type-Options: nosniff
X-Frame-Options: DENY
Referrer-Policy: strict-origin-when-cross-origin
Permissions-Policy: camera=(), microphone=(), geolocation=()
```

Add `preload` to HSTS only as a deliberate decision: it needs every subdomain on HTTPS and is slow to undo.

## XSS

- Never inject unsanitized HTML.
- Avoid `innerHTML` / `{@html}` unless the value is sanitized first.
- Escape dynamic template values.
- Sanitize user HTML with a vetted local sanitizer, and only when there is no alternative.

## Third-party scripts

Load asynchronously. Use SRI when serving from a CDN. Audit quarterly. Self-host critical dependencies where practical.

## Forms

CSRF protection on every state-changing form. Rate-limit submission endpoints. Validate client **and** server side. Prefer honeypots or light anti-abuse controls over a heavy-handed CAPTCHA default. Session cookies: `Secure; HttpOnly; SameSite=Lax` (or `Strict`).
<!-- facts checked: 2026-12-22 -->
