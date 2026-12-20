-- Test script for ja locale-specific tokenizer

.bail on

-- Load the Japanese tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_ja

-- Create a test table using the Japanese tokenizer
CREATE VIRTUAL TABLE test_ja_v2 USING fts5(
    content,
    tokenize = 'icu_ja'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Japanese text
INSERT INTO test_ja_v2(content) VALUES ('日本語のテスト');
INSERT INTO test_ja_v2(content) VALUES ('ひらがなとカタカナのテスト');

-- Query the table
SELECT * FROM test_ja_v2 WHERE test_ja_v2 MATCH '日本語';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_ja_v2 WHERE test_ja_v2 MATCH '日本語';
SELECT * FROM test_ja_v2 WHERE test_ja_v2 MATCH 'テスト';
INSERT INTO assert_eq SELECT count(*), 2 FROM test_ja_v2 WHERE test_ja_v2 MATCH 'テスト';
