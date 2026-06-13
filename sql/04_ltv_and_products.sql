-- ============================================================
-- PulseIQ | Query 04 — Customer Lifetime Value Analysis
-- Business question: What is each customer worth long term?
-- ============================================================

WITH customer_stats AS (
    SELECT
        customer_id,
        country,
        MIN(order_date)                             AS first_purchase,
        MAX(order_date)                             AS last_purchase,
        MAX(order_date) - MIN(order_date)           AS customer_lifespan_days,
        COUNT(DISTINCT invoice_no)                  AS total_orders,
        ROUND(SUM(revenue)::numeric, 2)             AS total_spent,
        ROUND(AVG(revenue)::numeric, 2)             AS avg_order_value,
        COUNT(DISTINCT stock_code)                  AS unique_products_bought
    FROM vw_clean_transactions
    GROUP BY customer_id, country
)
SELECT
    customer_id,
    country,
    first_purchase,
    last_purchase,
    customer_lifespan_days,
    total_orders,
    total_spent,
    avg_order_value,
    unique_products_bought,
    -- Purchase frequency: orders per month
    ROUND(
        total_orders::numeric /
        NULLIF(customer_lifespan_days / 30.0, 0)
    , 2) AS orders_per_month,
    -- Simple LTV projection (annualised)
    ROUND(
        (total_spent / NULLIF(customer_lifespan_days, 0)) * 365
    , 2) AS projected_annual_ltv,
    -- LTV tier
    CASE
        WHEN total_spent >= 5000  THEN 'Platinum'
        WHEN total_spent >= 2000  THEN 'Gold'
        WHEN total_spent >= 500   THEN 'Silver'
        ELSE                           'Bronze'
    END AS ltv_tier
FROM customer_stats
ORDER BY total_spent DESC;

-- ============================================================
-- LTV tier summary
-- ============================================================

WITH customer_stats AS (
    SELECT
        customer_id,
        ROUND(SUM(revenue)::numeric, 2) AS total_spent,
        COUNT(DISTINCT invoice_no) AS total_orders
    FROM vw_clean_transactions
    GROUP BY customer_id
),
tiered AS (
    SELECT *,
        CASE
            WHEN total_spent >= 5000 THEN 'Platinum'
            WHEN total_spent >= 2000 THEN 'Gold'
            WHEN total_spent >= 500  THEN 'Silver'
            ELSE                          'Bronze'
        END AS ltv_tier
    FROM customer_stats
)
SELECT
    ltv_tier,
    COUNT(*)                                            AS customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct_customers,
    ROUND(SUM(total_spent)::numeric, 2)                 AS total_revenue,
    ROUND(SUM(total_spent) * 100.0 / SUM(SUM(total_spent)) OVER (), 1) AS pct_revenue,
    ROUND(AVG(total_spent)::numeric, 2)                 AS avg_spend,
    ROUND(AVG(total_orders)::numeric, 1)                AS avg_orders
FROM tiered
GROUP BY ltv_tier
ORDER BY avg_spend DESC;

-- ============================================================
-- Query 05 — Top Products & Basket Analysis
-- What do customers buy most? What's bought together?
-- ============================================================

-- Top 20 products by revenue
SELECT
    stock_code,
    description,
    COUNT(DISTINCT invoice_no)             AS times_ordered,
    SUM(quantity)                          AS total_units_sold,
    ROUND(SUM(revenue)::numeric, 2)        AS total_revenue,
    ROUND(AVG(unit_price)::numeric, 2)     AS avg_price,
    COUNT(DISTINCT customer_id)            AS unique_buyers
FROM vw_clean_transactions
GROUP BY stock_code, description
ORDER BY total_revenue DESC
LIMIT 20;

-- Average basket size per order
SELECT
    ROUND(AVG(basket_value)::numeric, 2)   AS avg_basket_value,
    ROUND(AVG(basket_items)::numeric, 1)   AS avg_items_per_order,
    MIN(basket_value)                      AS min_basket,
    MAX(basket_value)                      AS max_basket,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY basket_value) AS median_basket
FROM (
    SELECT
        invoice_no,
        SUM(revenue)   AS basket_value,
        SUM(quantity)  AS basket_items
    FROM vw_clean_transactions
    GROUP BY invoice_no
) baskets;

-- Revenue by country
SELECT
    country,
    COUNT(DISTINCT customer_id)            AS customers,
    COUNT(DISTINCT invoice_no)             AS orders,
    ROUND(SUM(revenue)::numeric, 2)        AS total_revenue,
    ROUND(AVG(revenue)::numeric, 2)        AS avg_order_value,
    ROUND((SUM(revenue) / SUM(SUM(revenue)) OVER () * 100)::numeric, 2) AS revenue_share_pct
FROM vw_clean_transactions
GROUP BY country
ORDER BY total_revenue DESC
LIMIT 15;
