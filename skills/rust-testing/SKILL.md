---
name: rust-testing
description: Use when writing, fixing, or reviewing Rust tests. Covers unit, integration, async, property-based, mocking, coverage. Triggers on "cargo test", "rust test", "#[test]", "tokio::test", "proptest", "rstest", "mockall".
---

# Rust Testing

Every new behavior and every bug fix ships a test that would catch its regression. Unit tests in a `#[cfg(test)] mod tests`; integration tests in `tests/`. No blanket coverage target: read the uncovered lines, hold critical business logic near 100%, and exclude generated and FFI code.

## Rulings

- **Choose the right tool:** `proptest` for invariants and round-trips (encode→decode, sort preserves length); `rstest` for table-driven cases; `mockall` only at trait boundaries, never on concrete types.
- **`#[should_panic(expected = "...")]`** — always pin the message substring. A bare `#[should_panic]` passes on the wrong panic.
- **Async:** `#[tokio::test]`. Wrap anything that could hang in `tokio::time::timeout(Duration::..., fut)` — don't trust an implicit timeout.
- **Benchmarks:** `criterion`, and wrap inputs in `std::hint::black_box(...)` so the optimizer can't delete the work you're measuring. (`criterion::black_box` is deprecated since criterion 0.6; `std::hint::black_box` is stable from Rust 1.66.)
- **Coverage:** `cargo llvm-cov` (install via `taiki-e/install-action` in CI) and read the uncovered lines. Gate with `--fail-under-lines <N>` only on a crate whose critical paths justify a number.
- **Doc-tests** are tests: every public example in `///` must compile and run. Mark non-running examples `no_run` or `ignore` deliberately, not by accident.

## Layout

```text
src/lib.rs          # unit tests in #[cfg(test)] mod tests
tests/api_test.rs   # integration: each file is its own binary
tests/common/mod.rs # shared test helpers
benches/            # criterion benchmarks
```

Name a test for the rule it enforces: `creates_user_with_valid_email`, `rejects_order_when_insufficient_stock`, `returns_none_when_not_found`. Never `test_user`.

## Commands

```bash
cargo test                  # all
cargo test -- --nocapture   # show println output
cargo test <name>           # pattern match
cargo test --lib            # unit only
cargo test --test api_test  # one integration binary
cargo test --doc            # doc-tests only
cargo llvm-cov              # coverage summary
cargo llvm-cov --html       # browsable report
```
