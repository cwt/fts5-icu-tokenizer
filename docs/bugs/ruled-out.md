---
type: lessons_learned
title: "Investigated and ruled out (not bugs)"
description: "Concerns checked during audits and confirmed not to be issues."
status: stable
sources:
  - src/fts5_icu.zig
  - src/tokenizer.zig
verified: human-reviewed
tags: [bugs, audit, false-positive]
timestamp: 2026-09-12T19:06:49Z
---

# Investigated and ruled out (not bugs)

Checked during the audits and confirmed **not** to be issues, so excluded
from the [bug tracker](index.md).

| Concern | Result |
|---------|--------|
| Entrypoint naming mismatch (`libfts5_icu_ja` vs `sqlite3_ftsicu_ja_init`) | **Not a bug.** Verified: `.load ./zig-out/lib/libfts5_icu_ja` succeeds; SQLite resolves the `ftsicu_ja` stem. Forcing the "expected" `sqlite3_fts5_icu_ja_init` fails (symbol not found), confirming the real entrypoints are correct. |
| Duplicate `sqlite3_api` symbol (declared in `fts5_icu.zig` and emitted by translate-c from `SQLITE_EXTENSION_INIT1`) | **Not a bug.** `nm` shows a single `B _sqlite3_api` definition; translate-c did not emit a conflicting global. |
| `api.iVersion < 3` check too strict | **Not a bug.** `sqlite3.h` comments state v2 APIs are available only if `iVersion >= 3` (currently always 3). |
| Memory leaks in `tokenizeText` | **Not a bug.** All `heap_*` buffers and `realloc` results are freed via `defer`; `dynBreak`/`dynTrans`/`ubrk_clone` results are all closed. Allocator unit tests pass. |
| `fts5_api` struct layout / field types | **Correct.** Matches `sqlite3.h` exactly, including `xFindTokenizer_v2` (`fts5_tokenizer_v2 **`) and `xFindTokenizer` (`fts5_tokenizer *`). |
| Malformed UTF-8 / emoji handling | **Safe.** No OOB or crash; unit tests `tokenizeText malformed UTF-8 and emoji safety` pass. |
| `destroy` frees `locale_slice` with the passed allocator (AUDIT.md item 4) | **Not a bug as described.** `create` and every caller (`icuCreate`/`icuDelete`, tests) pair the same allocator; under that create/destroy contract the passed allocator equals stored `self.allocator`, so both the cache and `locale_slice` are freed correctly. Passing a different allocator would also mis-free `self` itself — the audit's one-line fix is incomplete. Optional cleanup: drop the `allocator` parameter and free everything with `self.allocator`. |
| `docs/bugs/README.md` duplicates `index.md` (AUDIT.md item 5) | **Not a bug.** It is a tracked symlink to `index.md` for GitHub directory rendering, an allowed OKF convention. |
| `src/tokenizer.zig.orig` leftover (AUDIT.md item 5) | **Not a bug (housekeeping).** Ignored by `.hgignore` and not in `hg files`; contains debug prints and is not part of the build. Safe to delete manually. |
| `stack_dest` 2048 bytes vs heap fallback 4096 (AUDIT.md item 5) | **Not a bug.** The 4 KiB heap buffer is allocated once per call only for inputs >255 bytes and grows on demand; 2 KiB extra headroom, no correctness impact. |
| `getLocaleInfo` `len >= 2` guard / `@` split fragile (AUDIT.md item 5) | **Not a bug.** Splitting at `-_@` matches the language subtag (`"x@ja"` → `"x"` → default, matching `uloc_getLanguage`); case-insensitive subtag matching is covered by [Bug 21](021.md) tests. Only the alias-table duplication is real ([Bug 48](048.md)). |
| `CacheMutex` non-reentrant / `destroy` takes no lock (AUDIT.md item 6) | **Documented contract, not a bug.** The cache lock is released before `xToken` callbacks, so re-entrant `tokenizeText` cannot deadlock; FTS5 calls `xDelete` only after the last `xTokenize`, and `destroy` is exclusive by contract. |
| `tokenizeText` returns `SQLITE_OK` for empty text before override validation (AUDIT.md item 6) | **Not a defect.** Empty text emits no tokens and FTS5 short-circuits `nText <= 0` in `icuTokenizeInner` before `tokenizeText`; invalid overrides are rejected for all non-empty text ([Bug 20](020.md)). Optional consistency cleanup: validate the override before the early return. |
| `build.zig` `@hasField(OptimizeMode, ...)` alias hack (AUDIT.md item 6) | **Not a current bug.** Verified on Zig 0.16.0 and 0.17.1 (`-Osafe` / `-Ofast`); an unreleased-0.18 concern is speculative and should be revisited when 0.18 lands. |
