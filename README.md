# FTS5 ICU Tokenizer for SQLite (Zig 0.16.0, 0.17.0 & 0.17.1 Edition)


[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Zig Compatibility](https://img.shields.io/badge/zig-0.16.0%20%7C%200.17.1-F7A41D.svg)](#prerequisites)
[![Ask DeepWiki](https://img.shields.io/badge/Ask-DeepWiki-blue)](https://deepwiki.com/cwt/fts5-icu-tokenizer)
<!-- [![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/cwt/fts5-icu-tokenizer) -->

Version **7.2.2**


This project provides custom FTS5 tokenizers for SQLite implemented in **Zig 0.16.0** (with verified forward compatibility for **Zig 0.17.0** and **0.17.1**) using the International Components for Unicode (ICU) library to provide robust word segmentation and text normalization across multiple languages.

---

## Why Migrate to Zig 0.16.0?

This project was originally written in C with CMake. The rewrite to **Zig 0.16.0** resolves several fundamental issues inherent to C extension development:

### 1. Guaranteed Memory Safety & Zero Leaks
- **Old C Problem**: Error handling across temporary text buffers and ICU handles required fragile `goto cleanup;` branches. Missing a `free()` or `ubrk_close()` call on an error path caused memory leaks during high-throughput SQLite FTS indexing sessions.
- **Zig Solution**: First-class `defer` and `errdefer` semantics guarantee that every heap allocation (`allocator.alloc`, `allocator.create`) and ICU handle (`ubrk_close`, `utrans_close`) is deterministically cleaned up, even when errors occur mid-tokenization.

### 2. Elimination of Build System & Toolchain Fragility
- **Old C Problem**: Building cross-platform C extensions required complex CMake files, platform-specific Homebrew path workarounds (`brew --prefix icu4c`), Windows MSVC compiler flags (`/utf-8`), and external generators (`make`, `ninja`, Visual Studio).
- **Zig Solution**: `zig build` replaces CMake and custom shell build scripts entirely. Zig operates as a unified compiler and build driver (`zig cc` / `b.addTranslateC`), handling C header translation, compilation, and cross-compilation out of the box with zero external build tool dependencies.

### 3. Safe UTF-8 / UTF-16 Conversion & Bounds Checking
- **Old C Problem**: Manual UTF-8 to UTF-16 buffer sizing in C risked integer overflow (`nText > INT32_MAX / 2`) and undefined behavior when encountering invalid Unicode byte sequences.
- **Zig Solution**: Native standard library `std.unicode` provides safe UTF-8 decoding and codepoint iteration. Slice indexing in Zig is bounds-checked at runtime by default, preventing out-of-bounds buffer overflows.

### 4. Unified Codebase for FTS5 API v1 and v2
- **Old C Problem**: Supporting legacy FTS5 API v1 (for older RHEL / SQLite installations) alongside API v2 required maintaining duplicated C files (`fts5_icu.c` vs `fts5_icu_legacy.c`) and fragile macro token-pasting (`PASTE_IMPL`).
- **Zig Solution**: A single, clean Zig codebase (`src/fts5_icu.zig`) exports both v2 and legacy v1 extension entrypoints natively, controlled cleanly via `build.zig` build options.

### 5. Pure Zig C-Interop — No C Wrappers Needed
- **Old C Problem**: Calling ICU functions from C required a separate `icu_helper.c` file with thin wrapper functions to avoid symbol conflicts.
- **Zig Solution**: Zig's `addTranslateC` (`build.zig`) directly translates ICU and SQLite C headers into Zig `extern` declarations at build time. The Zig code calls ICU functions directly (`c.ubrk_open`, `c.utrans_openU`, `c.u_strToUTF8WithSub`) via the `c` module — no intermediate C wrapper file, no `@cImport`. The entire codebase is pure Zig.

### 6. Comptime Entry Point Generation — No More Repetitive Boilerplate
- **Old C Problem**: Each locale required a separate C file or a fragile macro (`PASTE_IMPL` `PASTE`) to produce the unique `sqlite3_ftsicuXX_init` symbol that SQLite's `.load` command resolves. Supporting 8 locales × 2 API versions meant 16 near-identical function definitions — easy to miss one, easy to get a name wrong.
- **Zig Solution**: A single `comptime` block generates all 35 entry points from one declarative table. The Zig compiler evaluates the loop at build time, producing the correct exported symbols automatically. Adding a new locale is a one-line addition to the table, not a copy-paste of an entire function. Each build exports only the entry points relevant to its locale — the universal library keeps the 3 non-locale-specific ones (`sqlite3_ftsicu_init`, `sqlite3_ftsicu_legacy_init`, `sqlite3_ftsiculegacy_init`) and each locale-specific library keeps its own 4 — so there is no redundant symbol bloat across the per-locale `.so` files.

### 7. Null-Safety Built Into the Type System
- **Old C Problem**: A `NULL` pointer in a C extension causes a silent crash. SQLite's entry point can receive `NULL` for `db` or `pApi` (e.g., from a malformed `.load` command), but the compiler won't warn you if you forget to check.
- **Zig Solution**: Pointers that can be null are marked explicitly with `?` (e.g., `?*c.sqlite3`). The compiler forces a null check before the pointer can be used as non-null, making it impossible to forget. Every entry point in this project validates both `db` and `pApi` at the top — enforced by the language, not by convention.

### 8. Thread Safety by Design — Clone per Call
- **Old C Problem**: ICU handles (`UBreakIterator`, `UTransliterator`) are not thread-safe. Sharing them across FTS5 queries required either global locks or careful per-thread management, both easy to get wrong under load.
- **Zig Solution**: Every `tokenizeText()` call isolates ICU handles before use. On ICU >= 69 the fast `ubrk_clone` path copies the handle; on older ICU (e.g. EL9 / ICU 67) a fresh `ubrk_open` is used as a fallback. There is no shared mutable state — each thread gets its own isolated copy. This makes the extension safe for concurrent FTS5 queries without locks, waits, or subtle data-race bugs. The pattern is verified by multi-threaded unit tests.

### 9. Stack-Buffer Optimization for Small Inputs
- **Old C Problem**: Every tokenization request, even for short strings, triggered heap allocation for UTF-16 conversion buffers, byte-offset maps, and transliteration scratch space. This added malloc/free overhead to every `MATCH` operation.
- **Zig Solution**: The tokenizer uses fixed-size stack buffers (512 elements) for the common case. If the input fits, zero heap allocations occur — the entire conversion and transliteration pipeline runs on the stack. Heap allocation is only used when the input exceeds the stack capacity. Small inputs (most real-world tokens) are processed with deterministic, allocation-free performance.

---

## Key Features

- **Built with Zig (0.16.0, 0.17.0 & 0.17.1)**: High-performance, memory-safe, zero-allocation runtime overhead.
- **FTS5 API v1 & v2 Support**: Full support for both current API v2 and legacy API v1 extension entrypoints.
- **ICU Word Segmentation & Transliteration**:
  - Word boundary iteration (`ubrk`)
  - Full script transliteration and text normalization (`utrans`)
- **Universal & Locale-Specific Tokenizers**:
  - `icu` (Universal multi-language rule set)
  - `icu_ja`, `icu_zh`, `icu_th`, `icu_ko`, `icu_ar`, `icu_ru`, `icu_he`, `icu_el` (Optimized locale rule sets)
- **Robust UTF-8 & Memory Handling**: Safe character index mapping and buffer handling.

---

## Quick Start

### Prerequisites
- **Zig** (`0.16.0`, `0.17.0`, or `0.17.1`)
- **SQLite3** development libraries
- **ICU** development libraries (`libicu-uc`, `libicu-i18n`)

| Platform | Dependencies | Notes |
|----------|--------------|-------|
| macOS | `brew install zig sqlite icu4c` | |
| Fedora 44+ | `dnf install sqlite-devel libicu-devel gcc zig` | Zig 0.16.0 in repos, no extra download |
| Debian 13 (stable) | `apt install libsqlite3-dev sqlite3 libicu-dev gcc wget xz-utils` + [Zig 0.16.0](https://ziglang.org/download/) | ICU 76, SQLite 3.46.1 (FTS5 API v1 only; v2 requires SQLite >= 3.47) |
| Ubuntu 26.04 LTS | `apt install libsqlite3-dev sqlite3 libicu-dev gcc wget xz-utils` + [Zig 0.16.0](https://ziglang.org/download/) | ICU 78, SQLite 3.46.1 (FTS5 API v1 only; v2 requires SQLite >= 3.47); repo zig is 0.14.1 — too old |
| AlmaLinux 10 (RHEL 10) | `dnf install sqlite-devel libicu-devel gcc wget xz` + [Zig 0.16.0](https://ziglang.org/download/) | ICU 74, SQLite 3.46.1 (FTS5 API v1 only; v2 requires SQLite >= 3.47) |
| AlmaLinux 9 (RHEL 9) | `dnf install sqlite-devel libicu-devel gcc wget xz` + [Zig 0.16.0](https://ziglang.org/download/) | ICU 67 (`ubrk_clone` missing; uses `ubrk_open` fallback), SQLite 3.34.1 (FTS5 API v1 only) |

---

## Building & Testing

### 1. Build All Tokenizer Libraries
```bash
# Build with default zig in PATH
zig build

# Or use the build helper (cleans cache by default; --rebuild skips cache cleaning)
./scripts/build.sh

# Or specify a custom Zig binary / version (e.g. Zig 0.17.1)
ZIG=/path/to/zig-0.17.1/zig ./scripts/build.sh
```
This produces shared dynamic libraries in `zig-out/lib/` (symlinked to `./build`):
- **API v2 (SQLite ≥ 3.47.0)**:
  - `libfts5_icu.so` (or `.dylib`) — Universal multi-language tokenizer
  - `libfts5_icu_ja.so` — Japanese (`icu_ja`)
  - `libfts5_icu_zh.so` — Chinese (`icu_zh`)
  - `libfts5_icu_th.so` — Thai (`icu_th`)
  - `libfts5_icu_ko.so` — Korean (`icu_ko`)
  - `libfts5_icu_ar.so` — Arabic (`icu_ar`)
  - `libfts5_icu_ru.so` — Russian (`icu_ru`)
  - `libfts5_icu_he.so` — Hebrew (`icu_he`)
  - `libfts5_icu_el.so` — Greek (`icu_el`)
- **API v1 Legacy (SQLite < 3.47.0 / LTS distros like EL8/EL9, Ubuntu 22.04/24.04, Debian 11/12)**:
  - `libfts5_icu_legacy.so` — Universal multi-language tokenizer (legacy)
  - `libfts5_icu_<locale>_legacy.so` — Locale-specific tokenizers (legacy)

> [!NOTE]
> Library filenames follow a strict 1:1 contract: un-suffixed libraries are always API v2; libraries with the `_legacy` suffix are always API v1.

### 2. Run Tests
```bash
# Run unit tests (runs in both ReleaseSafe and ReleaseFast)
zig build test
# (Optional: run a specific tier via `zig build test-safe` or `zig build test-fast`)

# Run ICU transliterator tests
zig build run-transliterator

# Run locale-specific transliterator tests
zig build run-locale-tests

# Run locale tokenizer test
zig build run-tokenizer-test

# Run full SQL test suites
./scripts/test.sh             # Quick test of universal & Japanese (API v2; supports --rebuild)
./scripts/test_legacy.sh      # Quick test of universal & Japanese (API v1; supports --rebuild)
./scripts/test_all.sh         # Comprehensive test across all locales (API v2)
./scripts/test_all_legacy.sh  # Comprehensive test across all locales (API v1 legacy)
```

### Containerized Builds

Pre-built container images for CI or offline builds:

```bash
# Fedora 44 (Zig 0.16.0 from repos)
podman build -f .container/Containerfile -t fts5-icu:f44 .

# Debian 13 (stable)
podman build -f .container/Containerfile.debian -t fts5-icu:debian .

# Ubuntu 26.04 LTS
podman build -f .container/Containerfile.ubuntu -t fts5-icu:ubuntu .

# AlmaLinux 10 (RHEL 10 compatible)
podman build -f .container/Containerfile.el10 -t fts5-icu:el10 .

# AlmaLinux 9 (RHEL 9 compatible)
podman build -f .container/Containerfile.el9 -t fts5-icu:el9 .

# Build inside container
podman run --rm -v "$PWD:/workspace:Z" fts5-icu:f44 ./scripts/build.sh

# Or build with a specific Zig version inside the container
podman run --rm -v "$PWD:/workspace:Z" -e ZIG=/usr/local/bin/zig-0.17.1 fts5-icu:f44 ./scripts/build.sh
```

### Running Tests Inside Containers

Once an image is built, mount the project and run the test suite:

```bash
# Fedora 44 — zig from dnf, no extra download needed
podman run --rm -v "$PWD:/workspace:Z" fts5-icu:f44 \
    bash -c "./scripts/build.sh && bash scripts/test_all_legacy.sh"

# Other images — zig is already pre-downloaded inside the image
podman run --rm -v "$PWD:/workspace:Z" fts5-icu:debian \
    bash -c "./scripts/build.sh && bash scripts/test_all_legacy.sh"
podman run --rm -v "$PWD:/workspace:Z" fts5-icu:ubuntu \
    bash -c "./scripts/build.sh && bash scripts/test_all_legacy.sh"
podman run --rm -v "$PWD:/workspace:Z" fts5-icu:el10 \
    bash -c "./scripts/build.sh && bash scripts/test_all_legacy.sh"
podman run --rm -v "$PWD:/workspace:Z" fts5-icu:el9 \
    bash -c "./scripts/build.sh && bash scripts/test_all_legacy.sh"
```

Each container rebuilds the project from scratch and runs every locale-specific
tokenizer test against a real SQLite instance loaded via `.load`.  The `:Z`
volume flag is required on SELinux-enabled hosts (Fedora, RHEL, AlmaLinux).

A one-liner to build and test across all five distros:

```bash
for img in f44 debian ubuntu el10 el9; do
    echo "=== fts5-icu:$img ==="
    podman run --rm -v "$PWD:/workspace:Z" fts5-icu:$img \
        bash -c "./scripts/build.sh 2>&1 | tail -1 && bash scripts/test_all_legacy.sh 2>&1 | grep -E 'SUCCESS|ERROR'"
    echo
done
```

---

## Usage Examples

### Loading Universal Tokenizer
```sql
.load ./zig-out/lib/libfts5_icu

CREATE VIRTUAL TABLE documents USING fts5(content, tokenize = 'icu');
INSERT INTO documents(content) VALUES ('甜蜜蜜,你笑得甜蜜蜜-หวานปานน้ำผึ้ง,ยิ้มของคุณช่างหวานปานน้ำผึ้ง');
SELECT * FROM documents WHERE documents MATCH 'หวาน';
```

### Loading Locale-Specific Tokenizer (e.g. Thai)
```sql
.load ./zig-out/lib/libfts5_icu_th

CREATE VIRTUAL TABLE documents_th USING fts5(content, tokenize = 'icu_th');
INSERT INTO documents_th(content) VALUES ('การทดสอบภาษาไทยในระบบค้นหา');
SELECT * FROM documents_th WHERE documents_th MATCH 'ภาษา';
```

### Locale Override on the Universal Tokenizer
As an alternative to loading a per-locale library, the universal tokenizer
accepts the locale inline as a second FTS5 tokenizer argument — the token after
the space selects the locale rule set (e.g. `'icu th'` uses Thai word-breaking and
transliteration):

```sql
.load ./zig-out/lib/libfts5_icu

CREATE VIRTUAL TABLE documents_th2 USING fts5(content, tokenize = 'icu th');
SELECT * FROM documents_th2 WHERE documents_th2 MATCH 'ภาษา';
```

### Querying Version
```sql
.load ./zig-out/lib/libfts5_icu
SELECT fts5_icu_version(); -- Returns "7.2.2"
```

### Upgrading from v6.x


Version 7.0.0 changed the transliteration pipeline (pre-transliteration
architecture, Latin-ASCII on locale-specific *-Latin rules, and reversed
kana direction for Japanese). Existing FTS5 indexes built with v6.x
tokenizers are **NOT compatible** — queries will miss matches because
token forms have changed. Rebuild your FTS5 tables after upgrading:

```sql
-- For each affected FTS5 table:
INSERT INTO new_table(new_table) SELECT content FROM old_table;
DROP TABLE old_table;
ALTER TABLE new_table RENAME TO old_table;
```

### Upgrading from v7.0.0

Version 7.1.0 is a bug-fix release (Russian BGN mapping, Arabic/Hebrew
modifier-letter strip, whitespace-anchored position map, locale
validation) that **changes token forms** for Russian (русский → `russkiy`,
мой → `moy`, борщ → `borshch`) and Arabic (العربية → `alrbyt`), and
rejects unresolvable locales at table creation. FTS5 indexes built with
v7.0.0 tokenizers are **NOT compatible** — rebuild your FTS5 tables after
upgrading, using the same procedure shown above.

### Upgrading from v7.1.0

Version 7.1.1 is a correctness-fix release (third audit pass, bugs #19–#25
in `docs/bugs/`). Token forms are **unchanged for ordinary text**, so
existing FTS5 indexes remain compatible — with one exception: documents
containing Arabic honorific ligatures whose NFKD decomposition inserts
whitespace (e.g. ﷺ U+FDFA) were tokenized with corrupted byte ranges and
dropped words in ≤ 7.1.0 and are now handled correctly; rebuild tables
holding such documents (procedure shown above). Behavior changes to note:

- Query-time (v2 per-call) locale overrides are now validated like
  CREATE-time locales — invalid overrides return an error instead of
  silently using the wrong rules.
- Locale matching accepts case-insensitive spellings (`JA_JP`) and no
  longer hijacks unrelated languages sharing a two-letter prefix (`kok`,
  `arn`, `jam`).
- `zig build test` now runs the suite in Debug with safety checks enabled.

### Upgrading from v7.1.1

Version 7.2.0 is a minor feature and hardening release covering follow-up
audit findings (bugs #26–#35), query optimization, and dual toolchain support:

- **Universal CJK Rule Order (Bug #28)**: In `ICU_RULE_DEFAULT`, conversions
  (`Traditional-Simplified`, `Hiragana-Katakana`) now run *before* the final
  `Lower; NFKC`, aligning the universal chain with the dedicated `icu_ja`
  and `icu_zh` pipelines.
  > **Note**: Universal-tokenizer (`icu`) indexes containing Chinese or
  > Japanese text should be rebuilt after upgrading (using the procedure
  > shown above). Latin-script tokens are byte-identical.
- **Zig 0.16.0, 0.17.0 & 0.17.1 Toolchain Support**: Builds out of the box on
  Zig 0.16.0, 0.17.0, and 0.17.1 from the same source tree (configurable via
  `ZIG=/path/to/zig-0.17.1/zig ./scripts/build.sh`). Dynamic library search
  paths probe standard multiarch FHS directories (`/usr/lib`,
  `/usr/lib/*-linux-gnu`, `/lib64`, musl triplets) cleanly.
- **Query-Time Locale Cache (Bug #26)**: Added an atomics-based spin-yield cache
  for query-time (FTS5 v2 per-row) locale overrides, avoiding repeated handle
  initialization under concurrency.
- **Oversized Input Bounds Check (Bug #27)**: Added `max_text_len` (128 MiB)
  boundary returning `SQLITE_TOOBIG` or `error.TextTooLarge` before allocation
  to prevent integer overflow on untrusted lengths.
- **Defensive Hardening**: Added null pointer guards for FTS5 extension
  registration, bounded transliteration growth retries, and step-checking for
  FTS5 API retrieval (bugs #29–#32, #35).

### Upgrading from v7.2.1

Version 7.2.2 is a patch and hardening release covering the post-audit
review (bug #44) and the AUDIT.md validation pass (bugs #45–#49). Token
forms are unchanged for ordinary text, but see bug #46 below: documents
containing characters that expand under NFKD (such as U+FDFA) were indexed
incompletely by v7.2.1 and should be rebuilt so their tokens are found and
highlighted correctly.

Highlights of v7.2.2:
- **Position Mapping Around NFKD Ligatures (Bug #46)**: Token positions are
  now mapped per whitespace-delimited segment instead of by a global
  phantom-space count, so real words adjacent to NFKD-expanding characters
  are no longer dropped from the index or assigned wrong byte offsets.
- **Length Validation Hardening (Bugs #44, #47)**: ICU-reported token and
  normalized lengths are validated against their destination buffers before
  use; negative or over-capacity lengths are rejected instead of reaching
  unchecked casts or slices.
- **Null Contract Pointer Errors (Bug #49)**: The FTS5 v2 tokenizer entry
  point now returns `SQLITE_ERROR` for null contract pointers with positive
  text, instead of silently reporting success with zero tokens. Empty text
  remains a successful no-op.
- **Test Harness Assertions (Bug #45)**: SQL integration tests now assert
  expected row counts (and abort on mismatch); missing libraries or test
  scripts are treated as failures, and previously unwired SQL suites are
  run by the test runners.
- **Build Consolidation**: Build scripts are unified in
  `scripts/build.sh` (`build_all*.sh` removed) with strict 1:1 library
  naming (`libfts5_icu*` is API v2, `libfts5_icu*_legacy` is API v1; the
  `-Dapi_version` option is removed), a `--rebuild` fast path, and unit
  tests running under both ReleaseSafe and ReleaseFast. The macOS build
  now prefers Homebrew ICU 79 headers over the SDK's partial ICU 78
  headers.

### Upgrading from v7.2.0

Version 7.2.1 is a patch and hardening release covering the fifth audit pass
(bugs #36–#43). Token forms are **identical to v7.2.0**, so existing FTS5
indexes remain fully compatible and do not need to be rebuilt.

Highlights of v7.2.1:
- **Memory Leak Fixes (Bugs #36, #37)**: Fixed leak of `buf_with_nul` on `u_strToUTF8`
  failure during transliteration retry and eliminated heap buffer leakage across
  pre-transliteration retry loops when the initial attempt used stack memory.
- **Buffer Growth Bounds & Arithmetic Safety (Bug #38)**: Buffer growth calculations
  now widen arithmetic to `usize` before applying growth headroom and enforce
  `maxInt(i32)` limits, safely returning `error.TextTooLarge` / `SQLITE_TOOBIG` instead of
  overflowing.
- **Optimized CacheMutex (Bug #39)**: Replaced fallible, contending spinlock with an
  infallible test-and-test-and-set using `cmpxchgWeak` with relaxed loads and
  `std.atomic.spinLoopHint()`.
- **Single-Pass UTF-8 Decode (Bug #40)**: Unified UTF-8 decoding and byte offset mapping
  into a single pass (`convertUtf8ToUtf16Tolerant`) with an ASCII fast-path, eliminating
  redundant traversal.
- **Regional Locale Matching & Position Map Optimization (Bug #41)**: Resolved
  `isValidLocaleLanguage` rejecting regional-only ICU locales and optimized position
  mapping with a zero-whitespace fast-path.
- **Internal Refactoring & Test Harness Hardening (Bugs #42, #43)**: Consolidated rule
  feature sniffing, language alias checks, and build steps across `rules.zig`,
  `tokenizer.zig`, and `build.zig`; added strict exit code checking in `test_all_legacy.sh`,
  comprehensive AST checking in `lint-check.sh`, and updated Russian transliteration test queries.

---

## Supported Locales & ICU Rules


| Locale | Tokenizer Name | Default Transliteration Rules |
|--------|----------------|-------------------------------|
| `ja` | `icu_ja` | `NFKD; Hiragana-Katakana; Lower; NFKC` |
| `zh` | `icu_zh` | `NFKD; Traditional-Simplified; Lower; NFKC` |
| `th` | `icu_th` | `NFKD; Lower; NFKC` |
| `ko` | `icu_ko` | `NFKD; Lower; NFKC` |
| `ar` | `icu_ar` | `NFKD; Arabic-Latin; Latin-ASCII; Lower; NFKC` |
| `ru` | `icu_ru` | `NFKD; Russian-Latin/BGN; Latin-ASCII; Lower; NFKC` |
| `he` | `icu_he` | `NFKD; Hebrew-Latin; Latin-ASCII; Lower; NFKC` |
| `el` | `icu_el` | `NFKD; Greek-Latin; Latin-ASCII; Lower; NFKC` |
| — | `icu` (Universal) | `NFKD; Arabic-Latin; Russian-Latin/BGN; Hebrew-Latin; Greek-Latin; Latin-ASCII; Traditional-Simplified; Hiragana-Katakana; Lower; NFKC` |

### Transliteration Mapping Notes

These rules are verified identically on ICU 78 (Homebrew) and ICU 67.1.0 (AlmaLinux 9).

- **Russian — `Russian-Latin/BGN` (not `Cyrillic-Latin`)**: plain `Cyrillic-Latin`
  collapses distinct letters (щ/ш/с → `s`, ж/з → `z`), so борщ/борс → `bors`
  and жар/зар → `zar` become identical tokens. BGN keeps them distinct:
  борщ → `borshch`, шар → `shar`, жар → `zhar`, щи → `shchi`.
- **Russian — й pre-map**: BGN maps й → `i`, which would collide мой/мои → `moi`.
  The tokenizer pre-maps Cyrillic й/Й (U+0439/U+0419) to `y` in the UTF-16
  domain before transliteration (1:1 units, so byte offsets stay exact):
  мой → `moy`, мои → `moi`, русский → `russkiy`, ещё → `yeshche`.
- **Arabic/Hebrew — modifier-letter strip**: `Arabic-Latin` emits U+02BF (ʿ,
  hamza) and `Hebrew-Latin` can emit U+02BB (ʻ, ayin) / U+2019 (ʼ), which
  `Latin-ASCII` leaves in place. These are stripped from token text so tokens
  are pure ASCII: العربية → `alrbyt` (not `alʿrbyt`), قرآن → `qran`,
  سؤال → `swal`. Only the token text is compacted — byte ranges still point at
  the original word.
- The universal tokenizer (`icu`, empty locale) applies the same mappings,
  since its rule chain includes the `Russian-Latin/BGN` and `Arabic-Latin`
  legs.

---

## Project Structure

```
fts5-icu-tokenizer/
├── build.zig                  # Zig 0.16.0 build script
├── build.zig.zon              # Package manifest & fingerprint
├── src/
│   ├── fts5_icu.zig           # SQLite extension exports (v1 & v2 APIs)
│   ├── tokenizer.zig          # ICU tokenization & segmentation logic
│   ├── rules.zig              # Locale rules & suffix mapping
│   ├── c_includes.h           # C header input for translateC (provides ICU + SQLite Zig bindings)
│   ├── c_icu.zig              # Platform-agnostic ICU function name resolution
│   ├── test_transliterator.zig# Test runner
│   ├── locale_specific_tests.zig
│   └── test_locale_tokenizer.zig
└── tests/                     # SQL integration test suite
    └── *.sql
```

---

## Formatting
To format the codebase according to standard Zig style:
```bash
zig fmt .
```
