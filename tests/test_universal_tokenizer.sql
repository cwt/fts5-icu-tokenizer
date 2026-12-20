-- Test script for universal tokenizer

.bail on

-- Load the universal tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu

-- Create a test table using the universal tokenizer
CREATE VIRTUAL TABLE test_universal_v2 USING fts5(
    content,
    tokenize = 'icu'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert text in different languages
INSERT INTO test_universal_v2(content) VALUES ('中文测试');
INSERT INTO test_universal_v2(content) VALUES ('Français');
INSERT INTO test_universal_v2(content) VALUES ('русский');
INSERT INTO test_universal_v2(content) VALUES ('العربية');

-- Query the version
SELECT fts5_icu_version();

-- Query the table
SELECT * FROM test_universal_v2 WHERE test_universal_v2 MATCH '测试';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_universal_v2 WHERE test_universal_v2 MATCH '测试';
SELECT * FROM test_universal_v2 WHERE test_universal_v2 MATCH 'francais';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_universal_v2 WHERE test_universal_v2 MATCH 'francais';
SELECT * FROM test_universal_v2 WHERE test_universal_v2 MATCH 'russkiy';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_universal_v2 WHERE test_universal_v2 MATCH 'russkiy';
SELECT * FROM test_universal_v2 WHERE test_universal_v2 MATCH 'العربية';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_universal_v2 WHERE test_universal_v2 MATCH 'العربية';
