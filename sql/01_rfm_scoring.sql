-- ============================================================
-- PulseIQ | Query 01 — RFM Score Calculation
-- The core of this entire project
-- RFM = Recency, Frequency, Monetary
-- Business question: Who are our best customers?
-- ============================================================

-- Step 1: Calculate raw RFM values per customer
-- Recency  = how many days since last purchase (lower = better)
-- Frequency = how many orders placed (higher = better)
-- Monetary  = total money spent (higher = better)

WITH rfm_base AS (
    SELECT
        customer_id,
        country,
        MAX(order_date)                             AS last_order_date,
        -- Recency: days since last purchase from dataset's max date
        (SELECT MAX(order_date) FROM vw_clean_transactions)
            - MAX(order_date)                       AS recency_days,
        COUNT(DISTINCT invoice_no)                  AS frequency,
        ROUND(SUM(revenue)::numeric, 2)             AS monetary
    FROM vw_clean_transactions
    GROUP BY customer_id, country
),

-- Step 2: Score each metric 1–5 using NTILE
-- Recency: lower days = better = score 5 (reverse scoring)
-- Frequency: higher orders = better = score 5
-- Monetary: higher spend = better = score 5
rfm_scores AS (
    SELECT
        customer_id,
        country,
        last_order_date,
        recency_days,
        frequency,
        monetary,
        -- Recency scored in reverse (fewer days = higher score)
        NTILE(5) OVER (ORDER BY recency_days DESC)  AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)      AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)       AS m_score
    FROM rfm_base
),

-- Step 3: Combine into RFM segment string and total score
rfm_final AS (
    SELECT
        customer_id,
        country,
        last_order_date,
        recency_days,
        frequency,
        monetary,
        r_score,
        f_score,
        m_score,
        -- Combined score string e.g. '555' = best customer
        CONCAT(r_score::text, f_score::text, m_score::text) AS rfm_cell,
        -- Overall score (weighted: recency matters most)
        ROUND((r_score * 0.4 + f_score * 0.3 + m_score * 0.3)::numeric, 2) AS rfm_score
    FROM rfm_scores
)

SELECT * FROM rfm_final
ORDER BY rfm_score DESC;

-- ============================================================
-- Step 4: Assign human-readable segment labels
-- These are the segments that appear on the dashboard
-- ============================================================

WITH rfm_base AS (
    SELECT
        customer_id,
        country,
        MAX(order_date) AS last_order_date,
        (SELECT MAX(order_date) FROM vw_clean_transactions) - MAX(order_date) AS recency_days,
        COUNT(DISTINCT invoice_no) AS frequency,
        ROUND(SUM(revenue)::numeric, 2) AS monetary
    FROM vw_clean_transactions
    GROUP BY customer_id, country
),
rfm_scores AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)     AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score
    FROM rfm_base
)
SELECT
    customer_id,
    country,
    recency_days,
    frequency,
    monetary,
    r_score, f_score, m_score,
    ROUND((r_score * 0.4 + f_score * 0.3 + m_score * 0.3)::numeric, 2) AS rfm_score,
    -- Segment logic based on RFM score combinations
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4
            THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3
            THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2
            THEN 'New Customers'
        WHEN r_score >= 3 AND f_score >= 2 AND m_score >= 3
            THEN 'Potential Loyalists'
        WHEN r_score = 3 AND f_score = 3
            THEN 'Customers Needing Attention'
        WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3
            THEN 'At Risk'
        WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4
            THEN 'Cannot Lose Them'
        WHEN r_score <= 2 AND f_score <= 2
            THEN 'Lost'
        WHEN r_score >= 4 AND f_score <= 1
            THEN 'Recent Customers'
        ELSE 'About To Sleep'
    END AS segment
FROM rfm_scores
ORDER BY rfm_score DESC;
