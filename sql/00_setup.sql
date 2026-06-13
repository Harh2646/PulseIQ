-- ============================================================
-- PulseIQ | Database Setup
-- Run this first before any other SQL file
-- PostgreSQL 14+
-- ============================================================

-- Create the database (run from psql as superuser)
-- CREATE DATABASE pulseiq;

-- Connect to it: \c pulseiq

DROP TABLE IF EXISTS transactions;

CREATE TABLE transactions (
    invoice_no      VARCHAR(20),
    stock_code      VARCHAR(20),
    description     VARCHAR(200),
    quantity        INT,
    invoice_date    TIMESTAMP,
    unit_price      NUMERIC(10, 3),
    customer_id     VARCHAR(10),
    country         VARCHAR(50)
);

-- Load data using pgAdmin Import/Export or psql COPY:
-- \COPY transactions(invoice_no,stock_code,description,quantity,invoice_date,unit_price,customer_id,country)
-- FROM '/path/to/online_retail.csv'
-- DELIMITER ',' CSV HEADER;

-- After loading, verify:
SELECT COUNT(*) AS total_rows FROM transactions;
-- Expected: ~541,909 rows

-- Basic sanity check
SELECT
    MIN(invoice_date)              AS earliest,
    MAX(invoice_date)              AS latest,
    COUNT(DISTINCT customer_id)    AS unique_customers,
    COUNT(DISTINCT stock_code)     AS unique_products,
    ROUND(SUM(quantity * unit_price)::numeric, 2) AS total_revenue
FROM transactions
WHERE customer_id IS NOT NULL
  AND quantity > 0
  AND unit_price > 0;

-- Clean view — exclude returns (negative quantity) and nulls
CREATE OR REPLACE VIEW vw_clean_transactions AS
SELECT
    invoice_no,
    stock_code,
    description,
    quantity,
    invoice_date,
    unit_price,
    customer_id,
    country,
    ROUND((quantity * unit_price)::numeric, 2) AS revenue,
    DATE(invoice_date) AS order_date
FROM transactions
WHERE customer_id IS NOT NULL
  AND quantity > 0
  AND unit_price > 0
  AND invoice_no NOT LIKE 'C%';  -- exclude cancelled orders

SELECT COUNT(*) FROM vw_clean_transactions;
-- Expected: ~397,000 rows after cleaning
