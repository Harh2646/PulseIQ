-- ============================================================
-- PulseIQ | Query 05 — Purchase Behaviour & Trends
-- Business question: When do customers buy and how often?
-- ============================================================

-- Monthly revenue trend
SELECT
    DATE_TRUNC('month', order_date)        AS month,
    TO_CHAR(order_date, 'Mon YYYY')        AS month_label,
    COUNT(DISTINCT customer_id)            AS active_customers,
    COUNT(DISTINCT invoice_no)             AS total_orders,
    ROUND(SUM(revenue)::numeric, 2)        AS monthly_revenue,
    ROUND(AVG(revenue)::numeric, 2)        AS avg_order_value
FROM vw_clean_transactions
GROUP BY DATE_TRUNC('month', order_date), TO_CHAR(order_date, 'Mon YYYY')
ORDER BY month;

-- ============================================================
-- Day of week analysis — which day gets most orders?
-- ============================================================

SELECT
    TO_CHAR(order_date, 'Day')             AS day_of_week,
    EXTRACT(DOW FROM order_date)           AS day_num,
    COUNT(DISTINCT invoice_no)             AS total_orders,
    ROUND(SUM(revenue)::numeric, 2)        AS total_revenue,
    ROUND(AVG(revenue)::numeric, 2)        AS avg_order_value,
    COUNT(DISTINCT customer_id)            AS unique_customers
FROM vw_clean_transactions
GROUP BY TO_CHAR(order_date, 'Day'), EXTRACT(DOW FROM order_date)
ORDER BY day_num;

-- ============================================================
-- Hour of day analysis — when do customers shop?
-- ============================================================

SELECT
    EXTRACT(HOUR FROM invoice_date)        AS hour_of_day,
    COUNT(DISTINCT invoice_no)             AS orders,
    ROUND(SUM(revenue)::numeric, 2)        AS revenue,
    COUNT(DISTINCT customer_id)            AS customers
FROM vw_clean_transactions
GROUP BY EXTRACT(HOUR FROM invoice_date)
ORDER BY hour_of_day;

-- ============================================================
-- Repeat purchase gap analysis
-- How many days between first and second purchase?
-- ============================================================

WITH ordered_purchases AS (
    SELECT
        customer_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY order_date
        ) AS purchase_number
    FROM (
        SELECT DISTINCT customer_id, order_date
        FROM vw_clean_transactions
    ) t
),
purchase_gaps AS (
    SELECT
        a.customer_id,
        a.order_date AS first_purchase,
        b.order_date AS second_purchase,
        b.order_date - a.order_date AS days_to_return
    FROM ordered_purchases a
    JOIN ordered_purchases b
        ON a.customer_id = b.customer_id
        AND a.purchase_number = 1
        AND b.purchase_number = 2
)
SELECT
    CASE
        WHEN days_to_return <= 7   THEN 'Within 1 week'
        WHEN days_to_return <= 30  THEN '1–4 weeks'
        WHEN days_to_return <= 60  THEN '1–2 months'
        WHEN days_to_return <= 90  THEN '2–3 months'
        ELSE                            '3+ months'
    END AS return_window,
    COUNT(*)                       AS customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM purchase_gaps
GROUP BY return_window
ORDER BY MIN(days_to_return);
