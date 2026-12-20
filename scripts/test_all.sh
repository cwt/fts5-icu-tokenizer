#!/bin/bash

# Test script for all supported locales and the universal tokenizer
# This script tests each built library with appropriate sample text

echo "Testing all supported locales and the universal tokenizer..."

# Prefer Homebrew sqlite3 (Apple's system sqlite3 lacks .load support)
if command -v brew &>/dev/null && [ -x "$(brew --prefix sqlite 2>/dev/null || brew --prefix sqlite3 2>/dev/null || echo /none)/bin/sqlite3" ]; then
    SQLITE3="$(brew --prefix sqlite 2>/dev/null || brew --prefix sqlite3)/bin/sqlite3"
elif command -v sqlite3 &> /dev/null; then
    SQLITE3=sqlite3
else
    echo "ERROR: sqlite3 is not installed or not in PATH"
    exit 1
fi

# Bug #33: track failures so the script exits non-zero when any test
# fails, instead of staying green unconditionally.
FAILED=0

# Detect shared library extension
case "$(uname -s)" in
    Darwin) LIB_EXT=dylib ;;
    *)      LIB_EXT=so ;;
esac

# Extract expected version from build.zig.zon
EXPECTED_VERSION=$(grep -E '\.version = "' build.zig.zon | sed -E 's/.*"([^"]+)".*/\1/')

# Test extension version function
echo ""
echo "=================================================="
echo "Testing extension version (v2)"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu.${LIB_EXT}" ]; then
    DETECTED_VERSION=$(${SQLITE3} :memory: ".load ./zig-out/lib/libfts5_icu" "SELECT fts5_icu_version();" 2>/dev/null)
    echo "Extension version: ${DETECTED_VERSION} (Expected: ${EXPECTED_VERSION})"
    if [ "${DETECTED_VERSION}" = "${EXPECTED_VERSION}" ]; then
        echo "SUCCESS: Version function test completed"
    else
        echo "ERROR: Version mismatch (Got: '${DETECTED_VERSION}', Expected: '${EXPECTED_VERSION}')"
        exit 1
    fi
else
    echo "ERROR: Universal tokenizer library not found"
    FAILED=1
fi

# Test the universal tokenizer
echo ""
echo "=================================================="
echo "Testing universal tokenizer"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu.${LIB_EXT}" ]; then
    ${SQLITE3} < ./tests/test_universal_tokenizer.sql
    if [ $? -ne 0 ]; then
        echo "ERROR: Test failed for universal tokenizer"
        FAILED=1
    else
        echo "SUCCESS: Universal tokenizer test completed"
    fi
else
    echo "ERROR: Universal tokenizer library not found"
    FAILED=1
fi

# Test malformed UTF-8 handling
echo ""
echo "=================================================="
echo "Testing malformed UTF-8 handling"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu.${LIB_EXT}" ]; then
    ${SQLITE3} < ./tests/test_malformed_utf8.sql
    if [ $? -ne 0 ]; then
        echo "ERROR: Test failed for malformed UTF-8 handling"
        FAILED=1
    else
        echo "SUCCESS: Malformed UTF-8 handling test completed"
    fi
else
    echo "ERROR: Universal tokenizer library not found"
    FAILED=1
fi

# Test creation-time locale argument
echo ""
echo "=================================================="
echo "Testing creation-time locale tokenizer"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu.${LIB_EXT}" ]; then
    ${SQLITE3} < ./tests/test_creation_time_locale.sql
    if [ $? -ne 0 ]; then
        echo "ERROR: Test failed for creation-time locale tokenizer"
        FAILED=1
    else
        echo "SUCCESS: Creation-time locale tokenizer test completed"
    fi
else
    echo "ERROR: Universal tokenizer library not found"
    FAILED=1
fi

# Test query-time locale support when the linked SQLite provides it
echo ""
echo "=================================================="
echo "Testing query-time locale tokenizer"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu.${LIB_EXT}" ]; then
    if ${SQLITE3} :memory: "CREATE VIRTUAL TABLE temp.locale_probe USING fts5(x, locale=1);" >/dev/null 2>&1; then
        ${SQLITE3} < ./tests/test_query_time_locale.sql
        if [ $? -ne 0 ]; then
            echo "ERROR: Test failed for query-time locale tokenizer"
            FAILED=1
        else
            echo "SUCCESS: Query-time locale tokenizer test completed"
        fi
    else
        echo "SKIPPING: SQLite $(${SQLITE3} --version | cut -d' ' -f1) lacks FTS5 locale support (test_query_time_locale.sql)"
    fi
else
    echo "ERROR: Universal tokenizer library not found"
    FAILED=1
fi

# Test locale-specific tokenizers
echo ""
echo "=================================================="
echo "Testing locale-specific tokenizers"
echo "=================================================="

# Define test cases: locale, test script file
TEST_CASES=(
    "ar:tests/test_ar_tokenizer.sql"
    "el:tests/test_el_tokenizer.sql"
    "he:tests/test_he_tokenizer.sql"
    "ja:tests/test_ja_tokenizer.sql"
    "ko:tests/test_ko_tokenizer.sql"
    "ru:tests/test_ru_tokenizer.sql"
    "th:tests/test_th_tokenizer.sql"
    "zh:tests/test_zh_tokenizer.sql"
)

# Test each locale
for test_case in "${TEST_CASES[@]}"; do
    locale="${test_case%%:*}"
    test_script="${test_case#*:}"
    
    echo ""
    echo "--------------------------------------------------"
    echo "Testing $locale tokenizer"
    echo "--------------------------------------------------"
    
    if [ -f "./zig-out/lib/libfts5_icu_${locale}.${LIB_EXT}" ]; then
        if [ -f "./$test_script" ]; then
            ${SQLITE3} < "./$test_script"
            if [ $? -ne 0 ]; then
                echo "ERROR: Test failed for $locale tokenizer"
                FAILED=1
            else
                echo "SUCCESS: $locale tokenizer test completed"
            fi
        else
            echo "ERROR: Test script $test_script not found"
            FAILED=1
        fi
    else
        echo "ERROR: Library libfts5_icu_${locale}.${LIB_EXT} not found"
        FAILED=1
    fi
done

echo ""
echo "=================================================="
echo "All locale-specific tokenizer tests completed!"
echo "=================================================="

echo ""
echo "============================================================================"
echo "Testing TH and ZH on the universal tokenizer with some expected failed cases"
echo "============================================================================"

if [ -f "./zig-out/lib/libfts5_icu.${LIB_EXT}" ]; then
    # Bug #33: without PIPESTATUS, $? belongs to sed and this test can
    # never fail.
    ${SQLITE3} < ./tests/test_universal_with_th_zh.sql | sed -e 's/|/ /g'  # format output for readability
    if [ "${PIPESTATUS[0]}" -ne 0 ]; then
        echo "ERROR: Test failed for TH/ZH on universal tokenizer"
        FAILED=1
    else
        echo "SUCCESS: TH/ZH on universal tokenizer test completed"
    fi
else
    echo "ERROR: Universal tokenizer library not found, skipping TH/ZH test"
    FAILED=1
fi

if [ "${FAILED}" -ne 0 ]; then
    echo "FAILURES DETECTED"
    exit 1
fi
