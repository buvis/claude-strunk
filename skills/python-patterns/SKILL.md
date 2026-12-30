---
name: python-patterns
description: Use when writing, reviewing, or refactoring Python code. Covers idioms, naming, traps, toolchain, and security. Triggers on Python file edits, "pythonic", "PEP 8", "python best practices", "python idioms", "bandit".
---

# Python Patterns

Pick a side. These are the rulings, not a tutorial.

## Idioms that earn their place

| Rule | Why |
|------|-----|
| `X \| Y`, not `Union[X, Y]` | Runtime syntax since 3.10; clearer. |
| `Protocol`, not `ABC`, for duck typing | Structural typing; no inheritance you don't control. |
| `@dataclass(frozen=True)` for immutable records, plain `dataclass` only when you must mutate, `NamedTuple` for lightweight immutable rows | Pydantic only when you need validation. |
| `raise New(...) from e` | Marks the explicit cause. A bare `raise New()` still chains implicitly ("During handling..."); use `from None` to suppress. |
| `@functools.wraps` on every decorator | Without it the wrapper loses `__name__`, `__doc__`, signature. |
| `pathlib.Path`, not `os.path` | One object, no string surgery. |

## Naming (PEP 8)

**Never name a `.py` file in kebab-case.** `import my-script` is a `SyntaxError`, though `importlib.import_module("my-script")` can load `my-script.py`. Use kebab-case for the `pyproject.toml` distribution name and CLI command, and map both to a `snake_case` module.

## Traps

```python
# Mutable default argument — shared across calls
def bad(items=[]): ...
def good(items=None):
    items = [] if items is None else items

# Without an inherited or declared __dict__, __slots__ blocks dynamic attributes.
# Use only on fixed, memory-sensitive classes you won't extend.

# __double_leading is name-mangled to _Class__double_leading.
# Surprises you in subclasses, pickling, and monkey-patching.

if value is None: ...             # never == None
```

Avoid `from module import *`. Use `isinstance`, never `type(x) ==`.

## Toolchain

**ruff** to format, sort imports and lint (`ruff format`, `ruff check --extend-select I --fix`). Type annotations on every function signature — no exceptions for "obvious" returns.

## Security

- Read secrets with `os.environ["API_KEY"]`, never `.get()` — a missing secret must raise `KeyError` at startup, not surface as `None` at request time.
- `python-dotenv` loads a local `.env` in development only. Never commit one.
- `bandit -r src/` for static security analysis.

<!-- facts checked: 2026-12-29 -->
