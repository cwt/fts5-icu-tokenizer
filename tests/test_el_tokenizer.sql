-- Test script for Greek locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_el

-- Create a test table using the Greek tokenizer
CREATE VIRTUAL TABLE test_el USING fts5(
    content,
    tokenize = 'icu_el'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Greek text
INSERT INTO test_el(content) VALUES ('Δοκιμή της ελληνικής γλώσσας');
INSERT INTO test_el(content) VALUES ('Παράδειγμα μηνύματος');

-- Query the table
SELECT * FROM test_el WHERE test_el MATCH 'Δοκιμή';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_el WHERE test_el MATCH 'Δοκιμή';
SELECT * FROM test_el WHERE test_el MATCH 'ελληνικής';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_el WHERE test_el MATCH 'ελληνικής';
