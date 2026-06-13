-- ============================================================
-- PulseIQ | Query 06 — Master RFM View for Power BI
-- This view powers the entire dashboard
-- Run this last — it depends on vw_clean_transactions
-- ============================================================

CREATE OR REPLACE VIEW vw_rfm_master AS
WITH rfm_base AS (
    SELECT
        customer_id,
        country,
        MAX(order_date)                              AS last_order_date,
        MIN(order_date)                              AS first_order_date,
        (SELECT MAX(order_date) FROM vw_clean_transactions)
            - MAX(order_date)                        AS recency_days,
        COUNT(DISTINCT invoice_no)                   AS frequency,
        ROUND(SUM(revenue)::numeric, 2)              AS monetary,
        COUNT(DISTINCT stock_code)                   AS unique_products,
        ROUND(AVG(revenue)::numeric, 2)              AS avg_order_value
    FROM vw_clean_transactions
    GROUP BY customer_id, country
),
rfm_scores AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC)   AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC)       AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC)        AS m_score
    FROM rfm_base
)
SELECT
    customer_id,
    country,
    last_order_date,
    first_order_date,
    recency_days,
    frequency,
    monetary,
    unique_products,
    avg_order_value,
    r_score,
    f_score,
    m_score,
    ROUND((r_score * 0.4 + f_score * 0.3 + m_score * 0.3)::numeric, 2) AS rfm_score,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'New Customers'
        WHEN r_score >= 3 AND f_score >= 2 AND m_score >= 3 THEN 'Potential Loyalists'
        WHEN r_score = 3  AND f_score = 3                   THEN 'Needs Attention'
        WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
        WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4 THEN 'Cannot Lose Them'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Lost'
        WHEN r_score >= 4 AND f_score <= 1                  THEN 'Recent Customers'
        ELSE                                                      'About To Sleep'
    END AS segment,
    -- LTV tier
    CASE
        WHEN monetary >= 5000 THEN 'Platinum'
        WHEN monetary >= 2000 THEN 'Gold'
        WHEN monetary >= 500  THEN 'Silver'
        ELSE                       'Bronze'
    END AS ltv_tier
FROM rfm_scores;

-- Verify
SELECT segment, COUNT(*) AS customers, ROUND(AVG(monetary)::numeric,2) AS avg_spend
FROM vw_rfm_master
GROUP BY segment
ORDER BY avg_spend DESC;
