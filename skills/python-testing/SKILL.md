---
name: python-testing
description: Use when writing, fixing, or reviewing Python tests with pytest. Covers fixtures, mocking, parametrization, coverage. Triggers on "pytest", "python test", "conftest", "pytest.mark", "parametrize", "pytest fixture", "python mock".
---

# Python Testing

Every new behavior and every bug fix ships a test that would catch its regression; for a bug fix, watch the test fail once against the old code. One behavior per test. No logic in tests. No blanket coverage target: coverage is a lens for finding untested logic, and critical paths (money, auth, data loss) deserve near-full coverage.

## Rulings

**Mocking**
- Patch where the name is *used*, not where it's defined: `@patch("myapp.service.requests")`, not `@patch("requests")`.
- `autospec=True` so the mock rejects calls the real API would reject.
- Mock at the boundary (I/O, network, clock). Never mock the thing under test.
- Async: assert with `assert_awaited_once()`, not `assert_called_once()`.

**Fixtures**
- `yield` for teardown; the line after `yield` is the cleanup.
- Default to function scope. Widen to `module`/`session` only for genuinely expensive resources.
- `autouse` hides dependencies — use sparingly; prefer explicit injection.
- `tmp_path` for temp files (auto-cleanup, `Path` API), not `tempfile`.

**Parametrize**
- `@pytest.mark.parametrize` over loops — distinct test IDs, filterable with `-k`.
- Pass `ids=[...]` when params are objects or tuples; pytest already auto-names plain str/int/bool readably.

**Config**
- One config in `pyproject.toml` (`[tool.pytest.ini_options]`), not a separate `pytest.ini`.
- `--strict-markers` so a typo'd marker fails instead of passing with only a `PytestUnknownMarkWarning`.
- Register custom markers — e.g. `slow`, `@pytest.mark.unit`, `@pytest.mark.integration` — so `--strict-markers` catches a typo.
- Coverage locally: `pytest --cov=src --cov-report=term-missing` — the missing-line report is the point; a bare percentage is not actionable.

**Async (pytest-asyncio)**
- Default mode is `strict`: an async test with no `@pytest.mark.asyncio` does not run. pytest 8.4+ fails it ("async def functions are not natively supported"); older pytest skips it with a warning. Set `asyncio_mode = "auto"` in `[tool.pytest.ini_options]` to drop the per-test marker.
- Use `@pytest_asyncio.fixture` for async fixtures in strict mode.

<!-- facts checked: 2026-12-29 -->
