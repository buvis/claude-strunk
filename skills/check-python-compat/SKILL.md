---
name: check-python-compat
description: Use when checking Python code for version-compatibility issues targeting 3.11+. Triggers on "check python compat", "python version issues", "python 3.11 compatible", "does this work on 3.11".
---

# Check Python Version Compatibility

Reference for writing Python code that works across 3.11–3.15. Consult `references/compat-table.md` for the full list.

## Workflow

### 1. Determine target version

Check `pyproject.toml` for `requires-python`. If not specified, ask.

### 2. Scan for incompatible patterns

Review code against the compatibility table in `references/compat-table.md`. Focus on:

- **Imports** — modules that don't exist in target version
- **Syntax** — features unavailable in target version
- **Behavioral differences** — same code, different results
- **Typing** — annotations that fail at runtime on older versions

### 3. Report findings

For each issue found:
- What the code does
- Which version it requires
- What the fix is for the target version

## Quick reference — most common traps

| Trap | Requires | Fix for 3.11 |
|------|----------|-------------|
| `type X = ...` statement | 3.12+ | `TypeAlias` annotation |
| `f"{x:{"y"}}"` nested quotes | 3.12+ | avoid quote reuse in f-strings |
| `distutils` | removed 3.12 | `setuptools` |
| `except A, B:` (no parens, no `as`) (PEP 758) | 3.14+ | `except (ValueError, TypeError):` |
| `t"..."` template strings (PEP 750) | 3.14+ | use f-strings or explicit string building |
