-- Test script for Korean locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_ko

-- Create a test table using the Korean tokenizer
CREATE VIRTUAL TABLE test_ko USING fts5(
    content,
    tokenize = 'icu_ko'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Korean text
INSERT INTO test_ko(content) VALUES ('한국어 테스트');
INSERT INTO test_ko(content) VALUES ('테스트 메시지');

-- Query the table
SELECT * FROM test_ko WHERE test_ko MATCH '한국어';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_ko WHERE test_ko MATCH '한국어';
SELECT * FROM test_ko WHERE test_ko MATCH '테스트';
INSERT INTO assert_eq SELECT count(*), 2 FROM test_ko WHERE test_ko MATCH '테스트';
