-- ============================================================
-- PulseIQ | Query 03 — Cohort Retention Analysis
-- Business question: Do customers come back after first purchase?
-- This is one of the most impressive SQL queries you can show
-- ============================================================

-- Step 1: Get each customer's first purchase month (their cohort)
WITH first_purchase AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(order_date)) AS cohort_month
    FROM vw_clean_transactions
    GROUP BY customer_id
),

-- Step 2: Get all months each customer was active
customer_activity AS (
    SELECT
        t.customer_id,
        DATE_TRUNC('month', t.order_date) AS activity_month
    FROM vw_clean_transactions t
    GROUP BY t.customer_id, DATE_TRUNC('month', t.order_date)
),

-- Step 3: Calculate month number (0 = first month, 1 = next month, etc.)
cohort_data AS (
    SELECT
        f.customer_id,
        f.cohort_month,
        a.activity_month,
        -- How many months after first purchase is this activity?
        EXTRACT(YEAR FROM AGE(a.activity_month, f.cohort_month)) * 12 +
        EXTRACT(MONTH FROM AGE(a.activity_month, f.cohort_month)) AS months_since_first
    FROM first_purchase f
    JOIN customer_activity a ON f.customer_id = a.customer_id
),

-- Step 4: Count cohort sizes
cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_id) AS cohort_size
    FROM first_purchase
    GROUP BY cohort_month
)

-- Step 5: Final retention table
SELECT
    cd.cohort_month,
    cs.cohort_size,
    cd.months_since_first,
    COUNT(DISTINCT cd.customer_id) AS retained_customers,
    ROUND(
        COUNT(DISTINCT cd.customer_id) * 100.0 / cs.cohort_size
    , 1) AS retention_rate_pct
FROM cohort_data cd
JOIN cohort_sizes cs ON cd.cohort_month = cs.cohort_month
WHERE cd.months_since_first <= 11  -- first 12 months
GROUP BY cd.cohort_month, cs.cohort_size, cd.months_since_first
ORDER BY cd.cohort_month, cd.months_since_first;

-- ============================================================
-- Month 0 retention is always 100% (first purchase month)
-- Look at Month 1, 2, 3 retention — how many came back?
-- Typical e-commerce: Month 1 retention = 20-30% is healthy
-- ============================================================

-- Overall average retention by month number
WITH first_purchase AS (
    SELECT customer_id,
           DATE_TRUNC('month', MIN(order_date)) AS cohort_month
    FROM vw_clean_transactions GROUP BY customer_id
),
customer_activity AS (
    SELECT customer_id,
           DATE_TRUNC('month', order_date) AS activity_month
    FROM vw_clean_transactions GROUP BY customer_id, DATE_TRUNC('month', order_date)
),
cohort_data AS (
    SELECT f.customer_id, f.cohort_month, a.activity_month,
        EXTRACT(YEAR FROM AGE(a.activity_month, f.cohort_month)) * 12 +
        EXTRACT(MONTH FROM AGE(a.activity_month, f.cohort_month)) AS months_since_first
    FROM first_purchase f JOIN customer_activity a ON f.customer_id = a.customer_id
),
cohort_sizes AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_size
    FROM first_purchase GROUP BY cohort_month
)
SELECT
    months_since_first,
    ROUND(AVG(retained_customers * 100.0 / cohort_size), 1) AS avg_retention_pct,
    SUM(retained_customers) AS total_retained
FROM (
    SELECT cd.cohort_month, cs.cohort_size, cd.months_since_first,
           COUNT(DISTINCT cd.customer_id) AS retained_customers
    FROM cohort_data cd
    JOIN cohort_sizes cs ON cd.cohort_month = cs.cohort_month
    WHERE cd.months_since_first <= 11
    GROUP BY cd.cohort_month, cs.cohort_size, cd.months_since_first
) sub
GROUP BY months_since_first
ORDER BY months_since_first;
