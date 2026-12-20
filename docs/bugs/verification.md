---
type: attested_computation
title: "Verification history"
description: "Build, test, and SQLite verification runs recorded per audit pass."
status: stable
sources:
  - build.zig
verified: human-reviewed
tags: [bugs, verification, testing]
timestamp: 2026-10-16T23:22:29+07:00
---

# Verification history


Recorded per audit pass for the [bug tracker](index.md). Re-run
`zig build`, `zig build test`, and `scripts/test_all.sh` after any change
to these areas.

## First pass (bugs #1–#7)

- `zig build` — passes.
- `zig build test` — passes (**15/15** unit tests; each fix added a
  dedicated regression/behavior test).
- `.load ./zig-out/lib/libfts5_icu` and `libfts5_icu_ja` — succeed against
  Homebrew SQLite 3.53.4; universal, per-locale, and `_legacy` entry points
  all tokenize correctly.
- `nm` inspection of `libfts5_icu.dylib` — single `sqlite3_api` definition,
  and exactly **35** `sqlite3_ftsicu*` entry-point symbols, identical to the
  hand-written set before the comptime refactor of [Bug 6](006.md).

## Second pass (bugs #8–#13)

- `zig build test` — 22/22 passing; full `zig build` passes.
- Bug #10 diagnosis was corrected before the fix (see [010.md](010.md)):
  the preflight length excludes the NUL, so the fix grows the buffer rather
  than shrinking the capacity.

## Probe-driven passes (bugs #14–#25)

- Empirical probes against Homebrew ICU 78 (macOS) and an AlmaLinux 9
  container (ICU 67.1.0).
- `zig build test` — 30/30 on ICU 78 (29/30 on ICU 67.1.0 — one
  pre-existing skip, the bug #11 clone-path test requiring ICU ≥ 69), plus
  the full `zig build` and the v1/v2 SQLite test suites.
- `zig build test` runs the suite (34 tests) in Debug with safety checks
  enabled (see [Bug 25](025.md)).

## Fourth pass (bugs #26–#35 & dual Zig 0.16.0 / 0.17.0)

- `zig build test` — **43/43** unit tests pass on both Zig 0.16.0 and Zig 0.17.0.
- Host macOS and container matrix: EL9 (ICU 67), EL10 (ICU 74), Debian 13 (ICU 76),
  Ubuntu 26.04 (ICU 78), and Fedora 44 (ICU 77) all pass `test_all_legacy.sh`
  and `test_all.sh` cleanly under both Zig 0.16.0 and 0.17.0.
- Multi-threaded query-time locale override caching verified under concurrent stress testing.
- Bounded transliteration retry and 128 MiB document size limits verified by regression tests.

## Fifth pass (bugs #36–#43 & release v7.2.1)

- `zig build test` — **59/59** unit tests pass on both Zig 0.16.0 and Zig 0.17.0.
- Host macOS: `scripts/test_all.sh` and `scripts/test_all_legacy.sh` cleanly pass across all 8 locales and universal tokenizer (API v1 & v2).
- Memory leak fixes on transliteration retry loops verified (#36, #37).
- Buffer growth widening to `usize` with `maxInt(i32)` overflow protection verified (#38).
- Contention-free infallible `CacheMutex` lock verified (#39).
- Unified single-pass UTF-8 conversion and offset mapping with ASCII fast-path verified (#40).
- Regional ICU locale language subtag matching and position map fast-path verified (#41).
- Code deduplication across rules, tokenizer, and build verified (#42).
- Legacy test runner failure tracking, AST lint checking, and Russian transliteration query in `test_universal_tokenizer.sql` verified (#43).

## Post-audit review (2026-12-20, bug #44)

- `zig build test` — **60/60** unit tests per optimization mode (ReleaseSafe and ReleaseFast) pass on both Zig 0.16.0 and Zig 0.17.1 with Homebrew ICU 79.1 on macOS.
- `scripts/test.sh` — passes (extension version 7.2.1; universal and Japanese SQL suites).
- `build.zig` macOS include precedence fixed: Homebrew `sqlite`/`icu4c` prefixes are added as `-I` before the SDK's `/usr/include`, so translate-C resolves all ICU headers from the linked ICU 79 instead of mixing SDK ICU 78 headers with Homebrew ICU 79. Generated bindings now reference `_79` symbols.
- Bug #44 destination-buffer length post-condition (rejecting negative and over-long lengths) and its regression test verified as part of the unit suite.

## AUDIT.md validation (2026-12-20, bugs #45–#49)

- Re-ran `zig build test` — **120/120** (60 tests × ReleaseSafe/ReleaseFast) pass on Zig 0.16.0 and 0.17.1 with Homebrew ICU 79.1; `scripts/test.sh` passes.
- Confirmed [Bug 46](046.md) on ICU 79.1: `a b ﷺ c` drops `a`/`b` from the index, and `MATCH 'sly'` highlights `[a]` (wrong byte range).
- Confirmed [Bug 45](045.md): `tests/*.sql` have no assertions; a zero-row query exits 0, and three SQL files are not wired into any script.
- Confirmed [Bug 47](047.md) (`tlen` → `norm_len` unchecked cast); the other cast sites in AUDIT.md item 3 are already guarded by `grownLen` or map invariants.
- Confirmed [Bug 48](048.md) (duplicate alias tables); non-bugs from AUDIT.md items 4–6 are recorded in [ruled-out.md](ruled-out.md).
- Confirmed [Bug 49](049.md) (`icuTokenizeInner` returns `SQLITE_OK` for null contract pointers).

## Open-bug fixes verification (2026-12-20, bugs #45–#49)

- `zig build test` — **62/62** unit tests per mode (124/124 total) pass with both Zig 0.16.0 and Zig 0.17.1 on macOS (Homebrew ICU 79.1), Debian 13 container (SQLite 3.46.1, ICU 76), Fedora 44 container (SQLite 3.51.2, ICU 77), and EL9 container (SQLite 3.34.1, ICU 67; one ICU-gated clone test skips as expected).
- macOS, both Zig versions: `scripts/build.sh` plus `test.sh`, `test_legacy.sh`, `test_all.sh`, `test_all_legacy.sh` pass; negative checks (wrong expected row count, missing library, wrong-token query) exit 1.
- Linux containers: Debian 13 and EL9 pass `test_legacy.sh` and `test_all_legacy.sh` with both Zig versions (SQLite < v2-API version); Fedora 44 passes all four scripts with both Zig versions (includes query-time locale assertions).
- [Bug 46](046.md) reproduction now matches `a`, `b`, and `c` in `a b ﷺ c`, with `sly` no longer matching or highlighting `a`'s bytes.
