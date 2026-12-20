-- Test script for query-time and insert-time dynamic locale tokenization

.bail on

-- Load the universal tokenizer
.load ./zig-out/lib/libfts5_icu

-- Create an FTS5 table with locale=1 support enabled
CREATE VIRTUAL TABLE documents_dynamic USING fts5(
    content,
    tokenize = 'icu',
    locale = 1
);

-- Assertions fail the script (with .bail on) when counts mismatch.
CREATE TEMP TABLE assert_eq(actual INTEGER, expected INTEGER, CHECK (actual = expected));

-- Insert Thai text using fts5_locale with 'th' locale
INSERT INTO documents_dynamic(content) VALUES (fts5_locale('th', 'การทดสอบภาษาไทยในระบบค้นหา'));

-- Query using fts5_locale with 'th'
SELECT '--- Query with TH locale (word: ภาษา) ---';
SELECT * FROM documents_dynamic WHERE documents_dynamic MATCH fts5_locale('th', 'ภาษา');
INSERT INTO assert_eq SELECT count(*), 1 FROM documents_dynamic WHERE documents_dynamic MATCH fts5_locale('th', 'ภาษา');

SELECT '--- Query with TH locale (word: ระบบ) ---';
SELECT * FROM documents_dynamic WHERE documents_dynamic MATCH fts5_locale('th', 'ระบบ');
INSERT INTO assert_eq SELECT count(*), 1 FROM documents_dynamic WHERE documents_dynamic MATCH fts5_locale('th', 'ระบบ');

-- Insert Chinese text using fts5_locale with 'zh' locale
INSERT INTO documents_dynamic(content) VALUES (fts5_locale('zh', '繁體中文測試'));

-- Query using fts5_locale with 'zh'
SELECT '--- Query with ZH locale (word: 测试 - Simplified query against Traditional document) ---';
SELECT * FROM documents_dynamic WHERE documents_dynamic MATCH fts5_locale('zh', '测试');
INSERT INTO assert_eq SELECT count(*), 1 FROM documents_dynamic WHERE documents_dynamic MATCH fts5_locale('zh', '测试');
