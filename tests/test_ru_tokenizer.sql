-- Test script for Russian locale-specific tokenizer

.bail on

-- Load the locale-specific tokenizer (from zig-out directory)
.load ./zig-out/lib/libfts5_icu_ru

-- Create a test table using the Russian tokenizer
CREATE VIRTUAL TABLE test_ru USING fts5(
    content,
    tokenize = 'icu_ru'
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert some Russian text
INSERT INTO test_ru(content) VALUES ('Тестирование русского языка');
INSERT INTO test_ru(content) VALUES ('Пример сообщения');

-- Query the table
SELECT * FROM test_ru WHERE test_ru MATCH 'Тестирование';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_ru WHERE test_ru MATCH 'Тестирование';
SELECT * FROM test_ru WHERE test_ru MATCH 'русского';
INSERT INTO assert_eq SELECT count(*), 1 FROM test_ru WHERE test_ru MATCH 'русского';
