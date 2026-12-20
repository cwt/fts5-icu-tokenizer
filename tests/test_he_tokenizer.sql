-- Test script for Hebrew locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_he

-- Create a test table using the Hebrew tokenizer
CREATE VIRTUAL TABLE test_he USING fts5(
    content,
    tokenize = 'icu_he'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Hebrew text
INSERT INTO test_he(content) VALUES ('בדיקה של שפת העברית');
INSERT INTO test_he(content) VALUES ('הודעה לדוגמה');

-- Query the table
SELECT * FROM test_he WHERE test_he MATCH 'בדיקה';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_he WHERE test_he MATCH 'בדיקה';
SELECT * FROM test_he WHERE test_he MATCH 'העברית';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_he WHERE test_he MATCH 'העברית';
