---
type: index
title: "Bug Tracker — fts5-icu-tokenizer"
description: "One file per bug (#1–#49), plus ruled-out concerns and verification."
status: stable
sources:
  - docs/bugs/
verified: human-reviewed
tags: [bugs, tracker, index, issues]
timestamp: 2026-10-16T22:33:54+07:00
---

# Bugs — fts5-icu-tokenizer

Source-level audit findings for the FTS5 ICU tokenizer (Zig 0.16.0 / 0.17.0). Bugs
#1–#25 were filed across three passes and are all fixed and committed
separately, each with a dedicated regression test (`zig build test`).
Bugs #26–#35 were filed by a follow-up deep audit (memory safety, wrong
logic, unoptimized algorithms, duplication) and are all fixed.
Bugs #36–#43 were filed during the fifth audit pass (Zig 0.16/0.17 skill
review & deep code audit). Bug #44 is a post-audit defensive hardening entry
for the token-encoding length post-condition. Bugs #45–#49 were filed from
the 2026-12-20 `AUDIT.md` validation and are fixed.

- [Ruled out (not bugs)](ruled-out.md)
- [Verification history](verification.md)
- [Minor notes (style/hardening, unnumbered)](minor-notes.md)

## Severity legend

- **HIGH** — correctness/thread-safety defect that can corrupt results or
  crash under realistic conditions.
- **MEDIUM** — correctness defect that silently loses data or produces
  wrong output in non-exotic inputs.
- **LOW** — edge-case correctness issue or dead code / duplication with no
  runtime impact.

## Status by pass

| Pass | Bugs | Status |
|------|------|--------|
| First audit | #1–#7 | All FIXED |
| Second audit (2026) | #8–#13 | All FIXED |
| Second pass, probe-driven (ICU 78 + 67.1.0) | #14–#18 | All FIXED |
| Third pass, probe-driven (ICU 78) | #19–#25 | All FIXED |
| Follow-up deep audit (2026-09-12) | #26–#35 | All FIXED |
| Fifth pass, deep code audit (2026-10-16) | #36–#43 | All FIXED |
| Post-audit review (2026-12-20) | #44 | FIXED |
| AUDIT.md validation (2026-12-20) | #45–#49 | All FIXED |

| Severity | Count |
|---|---:|
| HIGH | 6 |
| MEDIUM | 9 |
| LOW | 34 |
| **Total** | **49** |

## All Bugs

| # | Title | Severity | Status |
|---|---|---|---|
| [1](001.md) | Transliterator shared across threads | HIGH | Fixed |
| [2](002.md) | Silent token drop on transliteration buffer overflow | MEDIUM | Fixed |
| [3](003.md) | transliterateString errors instead of growing on overflow | MEDIUM | Fixed |
| [4](004.md) | Edge-case UTF-16 truncation of the final character | LOW | Fixed |
| [5](005.md) | Dead code: getSuffixForLocale / LocaleInfo.suffix | LOW | Fixed |
| [6](006.md) | Duplicated init paths, entrypoints, resolver fallbacks | LOW | Fixed |
| [7](007.md) | utf8ToUtf16Alloc reinvented UTF-8 to UTF-16 via ICU | LOW | Fixed |
| [8](008.md) | Double-free in transliterateString on OOM during growth | MEDIUM | Fixed |
| [9](009.md) | Tokenizer name passed as locale override | MEDIUM | Fixed |
| [10](010.md) | u_strToUTF8 buffer one byte too small (heap overflow) | LOW | Fixed |
| [11](011.md) | Dead resolver: icu.ubrk_clone never called | LOW | Fixed |
| [12](012.md) | Dead code: u_strFromUTF8 resolver and icu_funcs entry | LOW | Fixed |
| [13](013.md) | All 35 entrypoints compiled into every locale library | LOW | Fixed |
| [14](014.md) | Cyrillic-Latin collapses distinct letters; й maps to i | HIGH | Fixed |
| [15](015.md) | Whole-string proportional position map skews offsets | HIGH | Fixed |
| [16](016.md) | Invalid locale silently accepted via root fallback | LOW | Fixed |
| [17](017.md) | ICU < 69 fallback ignored the per-call override locale | LOW | Fixed |
| [18](018.md) | Arabic/Hebrew tokens retain non-ASCII modifier letters | LOW | Fixed |
| [19](019.md) | NFKD ligature expansion corrupts the token stream | HIGH | Fixed |
| [20](020.md) | Query-time override_locale bypassed locale validation | MEDIUM | Fixed |
| [21](021.md) | getLocaleInfo matching case-sensitive and unanchored | LOW | Fixed |
| [22](022.md) | Pre-ICU-69 builds impossible although the fallback exists | LOW | Fixed |
| [23](023.md) | Dead build_options import in tokenizer.zig | LOW | Fixed |
| [24](024.md) | build.zig duplicate artifacts with -Dlocale | LOW | Fixed |
| [25](025.md) | Unit tests ran under ReleaseFast | LOW | Fixed |
| [26](026.md) | Per-row full ICU open on the query-time override path | MEDIUM | Fixed |
| [27](027.md) | Unchecked @intCast on untrusted FTS5 text lengths | MEDIUM | Fixed |
| [28](028.md) | ICU_RULE_DEFAULT pipeline order diverges from JA/ZH | LOW | Fixed |
| [29](029.md) | Single-retry overflow handling; silent drop on second overflow | LOW | Fixed |
| [30](030.md) | Missing null checks on FTS5/extension pointers | LOW | Fixed |
| [31](031.md) | Position-map safety rests entirely on phantom math | LOW | Fixed |
| [32](032.md) | getFts5Api ignores bind/step return codes | LOW | Fixed |
| [33](033.md) | Test harness cannot fail | LOW | Fixed |
| [34](034.md) | Unfactored duplication across tokenizer, resolvers, build | LOW | Fixed |
| [35](035.md) | 16-byte language buffer rejects long language subtags | LOW | Fixed |
| [36](036.md) | Leak of buf_with_nul on u_strToUTF8 failure in transliterateString | LOW | Fixed |
| [37](037.md) | Memory leak in tokenizeText pre-transliteration retry loop when use_stack is true | HIGH | Fixed |
| [38](038.md) | Signed i32 arithmetic overflow on buffer growth calculations | MEDIUM | Fixed |
| [39](039.md) | CacheMutex spinlock contention and fallible Thread.yield | LOW | Fixed |
| [40](040.md) | Double UTF-8 decode pass and duplicated decoder in tokenizeText | MEDIUM | Fixed |
| [41](041.md) | isValidLocaleLanguage misses regional-only ICU locales and redundant orig_space_total scan | LOW | Fixed |
| [42](042.md) | Remaining code duplication across rules.zig, tokenizer.zig, and build.zig | LOW | Fixed |
| [43](043.md) | Test harness defects in test_all_legacy.sh, lint-check.sh, and test_universal_tokenizer.sql | LOW | Fixed |
| [44](044.md) | Token-encoding loop lacked a destination-buffer length post-condition (hardening) | LOW | Fixed |
| [45](045.md) | SQL integration tests assert no results and pass on wrong tokenization | LOW | Fixed |
| [46](046.md) | Phantom-space count drops real tokens and mismaps offsets around NFKD ligatures | HIGH | Fixed |
| [47](047.md) | Unchecked ICU-reported normalized length cast before slicing | LOW | Fixed |
| [48](048.md) | Supported locale alias table duplicated in getLocaleInfo | LOW | Fixed |
| [49](049.md) | icuTokenizeInner returns SQLITE_OK on null FTS5 contract pointers | LOW | Fixed |
