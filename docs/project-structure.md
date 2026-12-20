---
type: architecture_guideline
title: "Project structure"
description: "Directory layout, file roles, build/test usage, and supported locales."
status: stable
sources:
  - docs/
verified: human-reviewed
tags: [structure, overview]
timestamp: 2026-10-16T23:22:29+07:00
stale_after: 2027-03-12T00:00:00Z
---


# FTS5 ICU Tokenizer - Project Structure

This document explains the organization of the FTS5 ICU Tokenizer project.

## Directory Structure

```
fts5-icu-tokenizer/
├── docs/                   # Documentation files
├── scripts/                # Build and utility scripts
├── src/                    # Zig source code files
├── tests/                  # Test scripts and SQL files
├── build.zig               # Zig build configuration
├── build.zig.zon           # Zig package dependencies & metadata
├── LICENSE                 # License information
├── README.md               # Main project documentation
└── .hg/                    # Mercurial version control directory
```

## Directory Details

### `docs/`
Documentation files (see [docs/index.md](index.md)):
- `build-test.md` - Instructions for building and testing all tokenizers
- `fts5-api-implementation.md` - Complete documentation on the FTS5 v2 API implementation
- `scripts-reference.md` - Reference guide for all scripts in the scripts directory
- `project-structure.md` - This overview of the project layout
- `bugs/` - Bug tracker, one file per bug plus verification history

### `scripts/`
Utility scripts for building and testing:
- `build.sh` - Builds all supported locales and the universal tokenizer (`--rebuild` to skip cache clearing)
- `test.sh` - Tests universal (incl. malformed UTF-8 and locale tests) & Japanese tokenizers (`--rebuild` supported)
- `test_legacy.sh` - Tests API v1 legacy universal (incl. malformed UTF-8 and creation-time locale) & Japanese tokenizers (`--rebuild` supported)
- `test_all.sh` - Tests all built API v2 libraries
- `test_all_legacy.sh` - Tests all built API v1 legacy libraries
- `code-format.sh` - Formats code using `zig fmt`
- `lint-check.sh` - Checks source code using `zig ast-check`

### `src/`
Source code files:
- `fts5_icu.zig` - Entrypoint for FTS5 ICU tokenizers (v1 & v2 APIs)
- `tokenizer.zig` - Core tokenization logic & ICU word boundary iterator
- `rules.zig` - Locale-specific transliteration & normalization rule mappings
- `compat.zig` - Cross-version compatibility shims for Zig 0.16.0 / 0.17.0
- `c_icu.zig` / `c_includes.h` - C interop bindings for ICU & SQLite APIs

### `tests/`
Test SQL scripts for each supported locale:
- `test_*_tokenizer.sql` - Individual test scripts for each locale
- `test_universal_tokenizer.sql` - Test script for the universal tokenizer

## Usage

### Building
To build all tokenizers:
```bash
./scripts/build.sh
```

### Testing
To test all built tokenizers:
```bash
./scripts/test_all.sh
```

### Individual Locale Testing
To test a specific locale:
```bash
sqlite3 < tests/test_ja_tokenizer.sql    # Japanese
sqlite3 < tests/test_zh_tokenizer.sql    # Chinese
# etc.
```

## Supported Locales

See [build-test.md](build-test.md) for a complete list of supported locales and their aliases.