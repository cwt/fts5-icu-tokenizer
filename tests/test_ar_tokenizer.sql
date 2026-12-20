-- Test script for Arabic locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_ar

-- Create a test table using the Arabic tokenizer
CREATE VIRTUAL TABLE test_ar USING fts5(
    content,
    tokenize = 'icu_ar'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Arabic text
INSERT INTO test_ar(content) VALUES ('اختبار اللغة العربية');
INSERT INTO test_ar(content) VALUES ('رسالة تجريبية');

-- Query the table
SELECT * FROM test_ar WHERE test_ar MATCH 'اختبار';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_ar WHERE test_ar MATCH 'اختبار';
SELECT * FROM test_ar WHERE test_ar MATCH 'العربية';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_ar WHERE test_ar MATCH 'العربية';
