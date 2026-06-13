-- ============================================================
-- PulseIQ | Query 02 — Segment Analysis
-- Business question: How big is each segment and what's it worth?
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
),
rfm_segmented AS (
    SELECT *,
        ROUND((r_score * 0.4 + f_score * 0.3 + m_score * 0.3)::numeric, 2) AS rfm_score,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
            WHEN r_score >= 4 AND f_score <= 2                  THEN 'New Customers'
            WHEN r_score >= 3 AND f_score >= 2 AND m_score >= 3 THEN 'Potential Loyalists'
            WHEN r_score = 3 AND f_score = 3                    THEN 'Customers Needing Attention'
            WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
            WHEN r_score <= 2 AND f_score >= 4 AND m_score >= 4 THEN 'Cannot Lose Them'
            WHEN r_score <= 2 AND f_score <= 2                  THEN 'Lost'
            WHEN r_score >= 4 AND f_score <= 1                  THEN 'Recent Customers'
            ELSE 'About To Sleep'
        END AS segment
    FROM rfm_scores
)

-- Segment summary: size, revenue, averages
SELECT
    segment,
    COUNT(*)                                        AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct_of_customers,
    ROUND(SUM(monetary)::numeric, 2)                AS total_revenue,
    ROUND(AVG(monetary)::numeric, 2)                AS avg_revenue_per_customer,
    ROUND(AVG(frequency)::numeric, 1)               AS avg_orders,
    ROUND(AVG(recency_days)::numeric, 0)            AS avg_recency_days,
    ROUND(AVG(rfm_score)::numeric, 2)               AS avg_rfm_score
FROM rfm_segmented
GROUP BY segment
ORDER BY avg_rfm_score DESC;

-- ============================================================
-- Champions deep dive — who exactly are our best customers?
-- ============================================================

WITH rfm_base AS (
    SELECT
        customer_id, country,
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
    ROUND((r_score * 0.4 + f_score * 0.3 + m_score * 0.3)::numeric, 2) AS rfm_score
FROM rfm_scores
WHERE r_score >= 4 AND f_score >= 4 AND m_score >= 4
ORDER BY rfm_score DESC, monetary DESC
LIMIT 20;
