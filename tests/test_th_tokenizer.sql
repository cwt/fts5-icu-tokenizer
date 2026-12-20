-- Test script for Thai locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_th

-- Create a test table using the Thai tokenizer
CREATE VIRTUAL TABLE test_th USING fts5(
    content,
    tokenize = 'icu_th'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Thai text
INSERT INTO test_th(content) VALUES ('การทดสอบภาษาไทย');
INSERT INTO test_th(content) VALUES ('ตัวอย่างข้อความภาษาไทย');

-- Query the table
SELECT * FROM test_th WHERE test_th MATCH 'ทดสอบ';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_th WHERE test_th MATCH 'ทดสอบ';
SELECT * FROM test_th WHERE test_th MATCH 'ภาษาไทย';
INSERT INTO assert_eq SELECT count(*), 2 FROM test_th WHERE test_th MATCH 'ภาษาไทย';
