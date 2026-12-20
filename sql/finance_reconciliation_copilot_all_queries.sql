-- Finance Reconciliation Copilot — all SQL in one file
-- Order: schema -> load data (SQLite) -> SQLite queries -> DuckDB queries -> general queries

-- ============================================================
-- 1. SCHEMA
-- Source file: sql/schema.sql
-- ============================================================
-- Schema for Finance Reconciliation Copilot
-- CSV source files are in data/raw and data/processed.

DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS invoices;
DROP TABLE IF EXISTS settlements;
DROP TABLE IF EXISTS erp_postings;
DROP TABLE IF EXISTS ground_truth_exceptions;
DROP TABLE IF EXISTS exceptions;

CREATE TABLE orders (
  order_id TEXT PRIMARY KEY,
  channel TEXT,
  company_code INTEGER,
  order_date DATE,
  gross_amount REAL,
  discount_amount REAL,
  tax_amount REAL,
  shipping_fee REAL,
  refund_amount REAL,
  expected_channel_fee REAL,
  expected_settlement REAL
);

CREATE TABLE invoices (
  invoice_id TEXT PRIMARY KEY,
  order_id TEXT,
  invoice_date DATE,
  invoice_amount REAL,
  company_code INTEGER
);

CREATE TABLE settlements (
  settlement_id TEXT PRIMARY KEY,
  order_id TEXT,
  settlement_date DATE,
  actual_channel_fee REAL,
  refund_amount REAL,
  actual_settlement REAL
);

CREATE TABLE erp_postings (
  posting_id TEXT PRIMARY KEY,
  order_id TEXT,
  company_code INTEGER,
  gl_account INTEGER,
  posting_type TEXT,
  debit REAL,
  credit REAL,
  posting_date DATE
);

CREATE TABLE ground_truth_exceptions (
  order_id TEXT,
  ground_truth_exception TEXT
);

CREATE TABLE exceptions (
  order_id TEXT,
  channel TEXT,
  company_code INTEGER,
  order_date DATE,
  settlement_date DATE,
  exception_type TEXT,
  root_cause TEXT,
  severity TEXT,
  severity_score INTEGER,
  exposure_amount REAL,
  expected_settlement REAL,
  actual_settlement REAL,
  variance_amount REAL,
  aging_days INTEGER,
  evidence TEXT,
  recommended_action TEXT,
  ai_explanation TEXT
);

-- ============================================================
-- 2. LOAD CSV DATA INTO SQLITE
-- Source file: sql/load_sqlite.sql
-- ============================================================
-- SQLite load script
-- Run from repository root:
--   sqlite3 erp_copilot.db < sql/load_sqlite.sql
-- Then run queries:
--   sqlite3 erp_copilot.db < sql/queries_sqlite.sql

.mode csv
.read sql/schema.sql
.import --skip 1 data/raw/orders.csv orders
.import --skip 1 data/raw/invoices.csv invoices
.import --skip 1 data/raw/settlements.csv settlements
.import --skip 1 data/raw/erp_postings.csv erp_postings
.import --skip 1 data/raw/ground_truth_exceptions.csv ground_truth_exceptions
.import --skip 1 data/processed/exceptions.csv exceptions

SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL SELECT 'invoices', COUNT(*) FROM invoices
UNION ALL SELECT 'settlements', COUNT(*) FROM settlements
UNION ALL SELECT 'erp_postings', COUNT(*) FROM erp_postings
UNION ALL SELECT 'ground_truth_exceptions', COUNT(*) FROM ground_truth_exceptions
UNION ALL SELECT 'exceptions', COUNT(*) FROM exceptions;

-- ============================================================
-- 3. SQLITE QUERIES
-- Source file: sql/queries_sqlite.sql
-- ============================================================
-- Runnable SQLite queries
-- First load CSVs using sql/load_sqlite.sql

-- KPI summary
SELECT COUNT(*) AS total_orders, ROUND(SUM(expected_settlement),2) AS total_expected_settlement FROM orders;
SELECT COUNT(*) AS exception_records, ROUND(SUM(exposure_amount),2) AS exposure_amount FROM exceptions;
SELECT root_cause, COUNT(*) AS exception_count, ROUND(SUM(exposure_amount),2) AS exposure
FROM exceptions GROUP BY root_cause ORDER BY exposure DESC;

-- Missing invoices: orders LEFT JOIN invoices
SELECT o.order_id, o.channel, o.company_code,
       ROUND(o.gross_amount - o.discount_amount + o.tax_amount + o.shipping_fee,2) AS expected_invoice_amount
FROM orders o
LEFT JOIN invoices i ON i.order_id = o.order_id
WHERE i.invoice_id IS NULL
LIMIT 20;

-- Duplicate revenue postings
SELECT order_id, COUNT(*) AS revenue_posting_count, ROUND(MAX(credit),2) AS duplicate_exposure
FROM erp_postings
WHERE posting_type = 'Revenue'
GROUP BY order_id
HAVING COUNT(*) > 1
LIMIT 20;

-- Fee mismatch
SELECT o.order_id, o.channel, o.expected_channel_fee, s.actual_channel_fee,
       ROUND(ABS(s.actual_channel_fee - o.expected_channel_fee),2) AS fee_difference
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
WHERE ABS(s.actual_channel_fee - o.expected_channel_fee) > 0.01
LIMIT 20;

-- Late settlement
SELECT o.order_id, o.channel, o.order_date, s.settlement_date,
       CAST(julianday(s.settlement_date) - julianday(o.order_date) AS INTEGER) AS aging_days,
       s.actual_settlement
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
WHERE julianday(s.settlement_date) - julianday(o.order_date) > 14
LIMIT 20;

-- Company code mismatch
SELECT o.order_id, o.company_code AS order_company_code, i.company_code AS invoice_company_code, i.invoice_amount
FROM orders o
JOIN invoices i ON i.order_id = o.order_id
WHERE o.company_code <> i.company_code
LIMIT 20;

-- Unexplained amount variance
SELECT o.order_id, o.channel, o.expected_settlement, s.actual_settlement,
       ROUND(s.actual_settlement - (o.gross_amount - o.discount_amount - s.actual_channel_fee - s.refund_amount + o.shipping_fee),2) AS unexplained_variance
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
WHERE ABS(s.actual_settlement - (o.gross_amount - o.discount_amount - s.actual_channel_fee - s.refund_amount + o.shipping_fee)) > 0.01
  AND ABS(s.actual_channel_fee - o.expected_channel_fee) <= 0.01
LIMIT 20;

-- Top priority worklist
SELECT order_id, channel, root_cause, severity, severity_score, exposure_amount, evidence, recommended_action
FROM exceptions
ORDER BY severity_score DESC, exposure_amount DESC
LIMIT 25;

-- ============================================================
-- 4. DUCKDB QUERIES (reads CSV directly)
-- Source file: sql/queries_duckdb.sql
-- ============================================================
-- DuckDB can query CSV files directly without loading tables first.
-- Run from repository root with: duckdb < sql/queries_duckdb.sql

SELECT COUNT(*) AS total_orders FROM read_csv_auto('data/raw/orders.csv');
SELECT COUNT(*) AS exception_records, ROUND(SUM(exposure_amount),2) AS exposure_amount
FROM read_csv_auto('data/processed/exceptions.csv');

SELECT o.order_id, o.channel, o.company_code
FROM read_csv_auto('data/raw/orders.csv') o
LEFT JOIN read_csv_auto('data/raw/invoices.csv') i ON i.order_id = o.order_id
WHERE i.invoice_id IS NULL
LIMIT 20;

SELECT root_cause, COUNT(*) AS exception_count, ROUND(SUM(exposure_amount),2) AS exposure
FROM read_csv_auto('data/processed/exceptions.csv')
GROUP BY root_cause
ORDER BY exposure DESC;

-- ============================================================
-- 5. GENERAL QUERIES
-- Source file: sql/queries.sql
-- ============================================================
-- Finance Reconciliation Copilot
-- SQL queries for reconciliation controls and KPIs
-- Assumes tables: orders, invoices, settlements, erp_postings

-- 1. KPI summary
SELECT
  COUNT(*) AS total_orders,
  SUM(expected_settlement) AS total_expected_settlement
FROM orders;

SELECT
  SUM(actual_settlement) AS total_actual_settlement,
  AVG(DATEDIFF(day, o.order_date, s.settlement_date)) AS avg_aging_days
FROM settlements s
JOIN orders o ON o.order_id = s.order_id;

-- 2. Missing invoices
SELECT
  o.order_id,
  o.channel,
  o.company_code,
  o.gross_amount,
  o.tax_amount,
  o.shipping_fee,
  (o.gross_amount - o.discount_amount + o.tax_amount + o.shipping_fee) AS expected_invoice_amount,
  'Missing Invoice' AS root_cause
FROM orders o
LEFT JOIN invoices i ON i.order_id = o.order_id
WHERE i.invoice_id IS NULL;

-- 3. Duplicate revenue postings
SELECT
  order_id,
  COUNT(*) AS revenue_posting_count,
  SUM(credit) AS total_revenue_credit,
  MAX(credit) AS duplicate_exposure
FROM erp_postings
WHERE posting_type = 'Revenue'
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 4. Channel fee mismatch
SELECT
  o.order_id,
  o.channel,
  o.expected_channel_fee,
  s.actual_channel_fee,
  ABS(s.actual_channel_fee - o.expected_channel_fee) AS fee_difference
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
WHERE ABS(s.actual_channel_fee - o.expected_channel_fee) > 0.01;

-- 5. Refund not in ERP
SELECT
  o.order_id,
  s.refund_amount,
  'Refund Not in ERP' AS root_cause
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
LEFT JOIN erp_postings p
  ON p.order_id = o.order_id
 AND LOWER(p.posting_type) LIKE '%refund%'
WHERE s.refund_amount > 0
  AND p.posting_id IS NULL;

-- 6. Late settlements (>14 days)
SELECT
  o.order_id,
  o.channel,
  o.order_date,
  s.settlement_date,
  DATEDIFF(day, o.order_date, s.settlement_date) AS aging_days,
  s.actual_settlement AS exposure_amount
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
WHERE DATEDIFF(day, o.order_date, s.settlement_date) > 14;

-- 7. Company code mismatch
SELECT
  o.order_id,
  o.company_code AS order_company_code,
  i.company_code AS invoice_company_code,
  i.invoice_amount AS exposure_amount
FROM orders o
JOIN invoices i ON i.order_id = o.order_id
WHERE o.company_code <> i.company_code;

-- 8. Unexplained amount variance
-- Explained settlement uses actual fee and actual refund.
SELECT
  o.order_id,
  o.channel,
  o.expected_settlement,
  s.actual_settlement,
  (o.gross_amount - o.discount_amount - s.actual_channel_fee - s.refund_amount + o.shipping_fee) AS explained_settlement,
  s.actual_settlement - (o.gross_amount - o.discount_amount - s.actual_channel_fee - s.refund_amount + o.shipping_fee) AS unexplained_variance
FROM orders o
JOIN settlements s ON s.order_id = o.order_id
WHERE ABS(s.actual_settlement - (o.gross_amount - o.discount_amount - s.actual_channel_fee - s.refund_amount + o.shipping_fee)) > 0.01
  AND ABS(s.actual_channel_fee - o.expected_channel_fee) <= 0.01;

-- 9. Root-cause summary from processed exceptions table
-- SELECT root_cause, COUNT(*) AS exception_count, SUM(exposure_amount) AS exposure
-- FROM exceptions
-- GROUP BY root_cause
-- ORDER BY exposure DESC;

-- 10. Channel summary from processed exceptions table
-- SELECT channel, COUNT(*) AS exception_count, SUM(exposure_amount) AS exposure
-- FROM exceptions
-- GROUP BY channel
-- ORDER BY exposure DESC;

-- 11. Top priority worklist
-- SELECT *
-- FROM exceptions
-- ORDER BY severity_score DESC, exposure_amount DESC
-- LIMIT 25;
