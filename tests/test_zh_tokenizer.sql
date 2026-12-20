-- Test script for Chinese locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_zh

-- Create a test table using the Chinese tokenizer
CREATE VIRTUAL TABLE test_zh USING fts5(
    content,
    tokenize = 'icu_zh'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Chinese text
INSERT INTO test_zh(content) VALUES ('中文测试');
INSERT INTO test_zh(content) VALUES ('繁體中文測試');

-- Query the table
SELECT * FROM test_zh WHERE test_zh MATCH '中文';
INSERT INTO assert_eq SELECT count(*), 2 FROM test_zh WHERE test_zh MATCH '中文';
SELECT * FROM test_zh WHERE test_zh MATCH '测试';
INSERT INTO assert_eq SELECT count(*), 2 FROM test_zh WHERE test_zh MATCH '测试';
