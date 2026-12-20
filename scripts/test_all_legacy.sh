#!/bin/bash

# Test script for all supported locales and the universal tokenizer using API v1
# This script tests each built library with appropriate sample text

echo "Testing all supported locales and the universal tokenizer (API v1)..."

# Prefer Homebrew sqlite3 (Apple's system sqlite3 lacks .load support)
if command -v brew &>/dev/null && [ -x "$(brew --prefix sqlite 2>/dev/null || brew --prefix sqlite3 2>/dev/null || echo /none)/bin/sqlite3" ]; then
    SQLITE3="$(brew --prefix sqlite 2>/dev/null || brew --prefix sqlite3)/bin/sqlite3"
elif command -v sqlite3 &> /dev/null; then
    SQLITE3=sqlite3
else
    echo "ERROR: sqlite3 is not installed or not in PATH"
    exit 1
fi

# Bug #33/#43: track failures so the script exits non-zero when any test fails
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
echo "Testing extension version (API v1)"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu_legacy.${LIB_EXT}" ]; then
    DETECTED_VERSION=$(${SQLITE3} :memory: ".load ./zig-out/lib/libfts5_icu_legacy" "SELECT fts5_icu_version();" 2>/dev/null)
    echo "Extension version (API v1): ${DETECTED_VERSION} (Expected: ${EXPECTED_VERSION})"
    if [ "${DETECTED_VERSION}" = "${EXPECTED_VERSION}" ]; then
        echo "SUCCESS: Version function test completed (API v1)"
    else
        echo "ERROR: Version mismatch (Got: '${DETECTED_VERSION}', Expected: '${EXPECTED_VERSION}')"
        exit 1
    fi
else
    echo "ERROR: Universal tokenizer library (API v1) not found"
    FAILED=1
fi

# Test the universal tokenizer
echo ""
echo "=================================================="
echo "Testing universal tokenizer (API v1)"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu_legacy.${LIB_EXT}" ]; then
    # Replace the library name in the SQL file to point to the legacy version in zig-out
    sed -E 's|\./zig-out/lib/libfts5_icu|\./zig-out/lib/libfts5_icu_legacy|g' ./tests/test_universal_tokenizer.sql | $SQLITE3
    if [ "${PIPESTATUS[1]}" -ne 0 ]; then
        echo "ERROR: Test failed for universal tokenizer (API v1)"
        FAILED=1
    else
        echo "SUCCESS: Universal tokenizer test completed (API v1)"
    fi
else
    echo "ERROR: Universal tokenizer library (API v1) not found"
    FAILED=1
fi

# Test malformed UTF-8 handling
echo ""
echo "=================================================="
echo "Testing malformed UTF-8 handling (API v1)"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu_legacy.${LIB_EXT}" ]; then
    sed -E 's|\./zig-out/lib/libfts5_icu|\./zig-out/lib/libfts5_icu_legacy|g' ./tests/test_malformed_utf8.sql | $SQLITE3
    if [ "${PIPESTATUS[1]}" -ne 0 ]; then
        echo "ERROR: Test failed for malformed UTF-8 handling (API v1)"
        FAILED=1
    else
        echo "SUCCESS: Malformed UTF-8 handling test completed (API v1)"
    fi
else
    echo "ERROR: Universal tokenizer library (API v1) not found"
    FAILED=1
fi

# Test creation-time locale argument
echo ""
echo "=================================================="
echo "Testing creation-time locale tokenizer (API v1)"
echo "=================================================="
if [ -f "./zig-out/lib/libfts5_icu_legacy.${LIB_EXT}" ]; then
    sed -E 's|\./zig-out/lib/libfts5_icu|\./zig-out/lib/libfts5_icu_legacy|g' ./tests/test_creation_time_locale.sql | $SQLITE3
    if [ "${PIPESTATUS[1]}" -ne 0 ]; then
        echo "ERROR: Test failed for creation-time locale tokenizer (API v1)"
        FAILED=1
    else
        echo "SUCCESS: Creation-time locale tokenizer test completed (API v1)"
    fi
else
    echo "ERROR: Universal tokenizer library (API v1) not found"
    FAILED=1
fi

# Test locale-specific tokenizers
echo ""
echo "=================================================="
echo "Testing locale-specific tokenizers (API v1)"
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
    echo "Testing $locale tokenizer (API v1)"
    echo "--------------------------------------------------"

    if [ -f "./zig-out/lib/libfts5_icu_${locale}_legacy.${LIB_EXT}" ]; then
        if [ -f "./$test_script" ]; then
            # Replace the library name in the SQL file to point to the legacy version in zig-out
            sed -E "s|\./zig-out/lib/libfts5_icu_${locale}|\./zig-out/lib/libfts5_icu_${locale}_legacy|g" "./$test_script" | $SQLITE3
            if [ "${PIPESTATUS[1]}" -ne 0 ]; then
                echo "ERROR: Test failed for $locale tokenizer (API v1)"
                FAILED=1
            else
                echo "SUCCESS: $locale tokenizer test completed (API v1)"
            fi
        else
            echo "ERROR: Test script $test_script not found"
            FAILED=1
        fi
    else
        echo "ERROR: Library libfts5_icu_${locale}_legacy.${LIB_EXT} not found"
        FAILED=1
    fi
done

echo ""
echo "=================================================="
echo "All locale-specific tokenizer tests completed (API v1)!"
echo "=================================================="

echo ""
echo "============================================================================"
echo "Testing TH and ZH on the universal tokenizer with some expected failed cases (API v1)"
echo "============================================================================"

if [ -f "./zig-out/lib/libfts5_icu_legacy.${LIB_EXT}" ]; then
    sed -E 's|\./zig-out/lib/libfts5_icu|\./zig-out/lib/libfts5_icu_legacy|g' ./tests/test_universal_with_th_zh.sql | $SQLITE3 | sed -e 's/|/ /g'  # format output for readability
    if [ "${PIPESTATUS[1]}" -ne 0 ]; then
        echo "ERROR: Test failed for TH/ZH on universal tokenizer (API v1)"
        FAILED=1
    else
        echo "SUCCESS: TH/ZH on universal tokenizer test completed (API v1)"
    fi
else
    echo "ERROR: Universal tokenizer library (API v1) not found, skipping TH/ZH test"
    FAILED=1
fi

if [ "${FAILED}" -ne 0 ]; then
    echo "FAILURES DETECTED"
    exit 1
fi
