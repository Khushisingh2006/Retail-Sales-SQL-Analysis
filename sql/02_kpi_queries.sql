-- ============================================================
-- 02_kpi_queries.sql
-- Retail Sales SQL Analysis — 30+ queries across revenue, product,
-- customer, store, and time-series KPIs.
-- Techniques used: multi-table JOINs, CTEs, window functions
-- (ROW_NUMBER, RANK, LAG, running totals, moving averages),
-- GROUP BY / HAVING aggregations.
-- Target: SQLite (database/retail_sales.db). Portable to
-- PostgreSQL/MySQL with trivial date-function changes (noted inline).
-- ============================================================


-- ============================================================
-- SECTION A — REVENUE KPIs
-- ============================================================

-- Q1. Total revenue, profit, and profit margin
SELECT
    ROUND(SUM(total_amount), 2) AS total_revenue,
    ROUND(SUM(profit), 2)        AS total_profit,
    ROUND(SUM(profit) * 100.0 / SUM(total_amount), 2) AS profit_margin_pct
FROM fact_transactions;

-- Q2. Total orders and average order value
SELECT
    COUNT(DISTINCT order_id)                          AS total_orders,
    ROUND(SUM(total_amount) * 1.0 / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM fact_transactions;

-- Q3. Revenue by year (JOIN not needed, pure aggregation)
SELECT
    strftime('%Y', transaction_date) AS year,
    ROUND(SUM(total_amount), 2) AS revenue,
    ROUND(SUM(profit), 2) AS profit
FROM fact_transactions
GROUP BY year
ORDER BY year;

-- Q4. Monthly revenue trend
SELECT
    strftime('%Y-%m', transaction_date) AS month,
    ROUND(SUM(total_amount), 2) AS revenue
FROM fact_transactions
GROUP BY month
ORDER BY month;

-- Q5. Monthly revenue growth % (window function: LAG)
WITH monthly AS (
    SELECT strftime('%Y-%m', transaction_date) AS month,
           SUM(total_amount) AS revenue
    FROM fact_transactions
    GROUP BY month
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(LAG(revenue) OVER (ORDER BY month), 2) AS prev_month_revenue,
    ROUND((revenue - LAG(revenue) OVER (ORDER BY month)) * 100.0
          / LAG(revenue) OVER (ORDER BY month), 2) AS mom_growth_pct
FROM monthly
ORDER BY month;

-- Q6. Running (cumulative) revenue total by month — window function
WITH monthly AS (
    SELECT strftime('%Y-%m', transaction_date) AS month,
           SUM(total_amount) AS revenue
    FROM fact_transactions
    GROUP BY month
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(SUM(revenue) OVER (ORDER BY month), 2) AS cumulative_revenue
FROM monthly
ORDER BY month;

-- Q7. 3-month moving average of revenue — window function
WITH monthly AS (
    SELECT strftime('%Y-%m', transaction_date) AS month,
           SUM(total_amount) AS revenue
    FROM fact_transactions
    GROUP BY month
)
SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3mo
FROM monthly
ORDER BY month;

-- Q8. Revenue by payment mode
SELECT payment_mode,
       COUNT(*) AS transactions,
       ROUND(SUM(total_amount), 2) AS revenue
FROM fact_transactions
GROUP BY payment_mode
ORDER BY revenue DESC;

-- Q9. Revenue by sales channel (Online vs In-Store)
SELECT channel,
       COUNT(*) AS transactions,
       ROUND(SUM(total_amount), 2) AS revenue,
       ROUND(AVG(total_amount), 2) AS avg_transaction_value
FROM fact_transactions
GROUP BY channel
ORDER BY revenue DESC;

-- Q10. Discount impact: revenue lost to discounts by month
SELECT
    strftime('%Y-%m', transaction_date) AS month,
    ROUND(SUM(discount_amount), 2) AS total_discount_given,
    ROUND(SUM(total_amount), 2) AS net_revenue,
    ROUND(SUM(discount_amount) * 100.0 / (SUM(total_amount) + SUM(discount_amount)), 2) AS discount_rate_pct
FROM fact_transactions
GROUP BY month
ORDER BY month;


-- ============================================================
-- SECTION B — PRODUCT KPIs (JOINs with dim_products)
-- ============================================================

-- Q11. Top 10 products by revenue (JOIN)
SELECT
    p.product_name,
    p.category,
    SUM(t.quantity) AS units_sold,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY revenue DESC
LIMIT 10;

-- Q12. Revenue and profit by category (JOIN + aggregation)
SELECT
    p.category,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    ROUND(SUM(t.profit), 2) AS profit,
    ROUND(SUM(t.profit) * 100.0 / SUM(t.total_amount), 2) AS margin_pct
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.category
ORDER BY revenue DESC;

-- Q13. Sub-category performance within each category (JOIN)
SELECT
    p.category,
    p.sub_category,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    COUNT(*) AS transactions
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.category, p.sub_category
ORDER BY p.category, revenue DESC;

-- Q14. Rank products within each category by revenue — window function (RANK)
WITH product_revenue AS (
    SELECT
        p.category,
        p.product_name,
        SUM(t.total_amount) AS revenue
    FROM fact_transactions t
    JOIN dim_products p ON p.product_id = t.product_id
    GROUP BY p.category, p.product_name
)
SELECT
    category,
    product_name,
    ROUND(revenue, 2) AS revenue,
    RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category
FROM product_revenue
ORDER BY category, rank_in_category;

-- Q15. Top-selling product per category (using ROW_NUMBER, filtered to rank 1)
WITH ranked AS (
    SELECT
        p.category,
        p.product_name,
        SUM(t.total_amount) AS revenue,
        ROW_NUMBER() OVER (PARTITION BY p.category ORDER BY SUM(t.total_amount) DESC) AS rn
    FROM fact_transactions t
    JOIN dim_products p ON p.product_id = t.product_id
    GROUP BY p.category, p.product_name
)
SELECT category, product_name, ROUND(revenue, 2) AS revenue
FROM ranked
WHERE rn = 1
ORDER BY revenue DESC;

-- Q16. Products with declining month-over-month sales — CTE + window function
WITH monthly_product AS (
    SELECT
        p.product_name,
        strftime('%Y-%m', t.transaction_date) AS month,
        SUM(t.total_amount) AS revenue
    FROM fact_transactions t
    JOIN dim_products p ON p.product_id = t.product_id
    GROUP BY p.product_name, month
),
with_growth AS (
    SELECT
        product_name,
        month,
        revenue,
        LAG(revenue) OVER (PARTITION BY product_name ORDER BY month) AS prev_revenue
    FROM monthly_product
)
SELECT product_name, month, ROUND(revenue,2) AS revenue, ROUND(prev_revenue,2) AS prev_revenue
FROM with_growth
WHERE prev_revenue IS NOT NULL AND revenue < prev_revenue
ORDER BY month DESC
LIMIT 20;

-- Q17. Products never returned/discounted heavily — HAVING clause
SELECT
    p.product_name,
    AVG(t.discount_pct) AS avg_discount_pct,
    SUM(t.total_amount) AS revenue
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.product_name
HAVING AVG(t.discount_pct) < 5
ORDER BY revenue DESC
LIMIT 15;

-- Q18. Average unit economics by category (price, cost, margin)
SELECT
    p.category,
    ROUND(AVG(p.unit_price), 2) AS avg_price,
    ROUND(AVG(p.unit_cost), 2) AS avg_cost,
    ROUND(AVG(p.unit_price - p.unit_cost) * 100.0 / AVG(p.unit_price), 2) AS avg_margin_pct
FROM dim_products p
GROUP BY p.category
ORDER BY avg_margin_pct DESC;

-- Q19. Units sold vs revenue efficiency (revenue per unit) by product
SELECT
    p.product_name,
    SUM(t.quantity) AS units_sold,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    ROUND(SUM(t.total_amount) / SUM(t.quantity), 2) AS revenue_per_unit
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.product_name
ORDER BY revenue_per_unit DESC
LIMIT 10;

-- Q20. Bottom 10 products by revenue (underperformers)
SELECT
    p.product_name,
    p.category,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY revenue ASC
LIMIT 10;


-- ============================================================
-- SECTION C — CUSTOMER KPIs (JOINs with dim_customers)
-- ============================================================

-- Q21. Top 10 customers by lifetime spend (JOIN)
SELECT
    c.customer_name,
    c.customer_segment,
    COUNT(DISTINCT t.order_id) AS orders,
    ROUND(SUM(t.total_amount), 2) AS lifetime_spend
FROM fact_transactions t
JOIN dim_customers c ON c.customer_id = t.customer_id
GROUP BY c.customer_id, c.customer_name, c.customer_segment
ORDER BY lifetime_spend DESC
LIMIT 10;

-- Q22. Revenue and average order value by customer segment
SELECT
    c.customer_segment,
    COUNT(DISTINCT c.customer_id) AS customers,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    ROUND(SUM(t.total_amount) / COUNT(DISTINCT t.order_id), 2) AS avg_order_value
FROM fact_transactions t
JOIN dim_customers c ON c.customer_id = t.customer_id
GROUP BY c.customer_segment
ORDER BY revenue DESC;

-- Q23. Customer purchase frequency ranking — window function (NTILE for quartiles)
WITH customer_orders AS (
    SELECT
        c.customer_id,
        c.customer_name,
        COUNT(DISTINCT t.order_id) AS order_count,
        SUM(t.total_amount) AS total_spend
    FROM fact_transactions t
    JOIN dim_customers c ON c.customer_id = t.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT
    customer_name,
    order_count,
    ROUND(total_spend, 2) AS total_spend,
    NTILE(4) OVER (ORDER BY total_spend DESC) AS spend_quartile
FROM customer_orders
ORDER BY total_spend DESC;

-- Q24. Repeat customers vs one-time buyers
WITH order_counts AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS orders
    FROM fact_transactions
    GROUP BY customer_id
)
SELECT
    CASE WHEN orders = 1 THEN 'One-time buyer' ELSE 'Repeat customer' END AS buyer_type,
    COUNT(*) AS customers
FROM order_counts
GROUP BY buyer_type;

-- Q25. Average days between signup and first purchase — JOIN + date math
SELECT
    c.customer_id,
    c.customer_name,
    c.signup_date,
    MIN(t.transaction_date) AS first_purchase_date,
    CAST(julianday(MIN(t.transaction_date)) - julianday(c.signup_date) AS INTEGER) AS days_to_first_purchase
FROM fact_transactions t
JOIN dim_customers c ON c.customer_id = t.customer_id
GROUP BY c.customer_id
ORDER BY days_to_first_purchase DESC
LIMIT 15;

-- Q26. Revenue by customer city and state (JOIN + aggregation)
SELECT
    c.state,
    c.city,
    COUNT(DISTINCT c.customer_id) AS customers,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_customers c ON c.customer_id = t.customer_id
GROUP BY c.state, c.city
ORDER BY revenue DESC
LIMIT 15;


-- ============================================================
-- SECTION D — STORE / REGIONAL KPIs (JOINs with dim_stores)
-- ============================================================

-- Q27. Revenue by store (JOIN)
SELECT
    s.store_name,
    s.region,
    COUNT(*) AS transactions,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_stores s ON s.store_id = t.store_id
GROUP BY s.store_id, s.store_name, s.region
ORDER BY revenue DESC;

-- Q28. Revenue by region, ranked — window function
WITH region_rev AS (
    SELECT s.region, SUM(t.total_amount) AS revenue
    FROM fact_transactions t
    JOIN dim_stores s ON s.store_id = t.store_id
    GROUP BY s.region
)
SELECT
    region,
    ROUND(revenue, 2) AS revenue,
    RANK() OVER (ORDER BY revenue DESC) AS region_rank,
    ROUND(revenue * 100.0 / SUM(revenue) OVER (), 2) AS pct_of_total_revenue
FROM region_rev
ORDER BY region_rank;

-- Q29. Best-performing store type by average transaction value
SELECT
    s.store_type,
    COUNT(*) AS transactions,
    ROUND(AVG(t.total_amount), 2) AS avg_transaction_value,
    ROUND(SUM(t.total_amount), 2) AS total_revenue
FROM fact_transactions t
JOIN dim_stores s ON s.store_id = t.store_id
GROUP BY s.store_type
ORDER BY avg_transaction_value DESC;

-- Q30. Three-table JOIN: top category per store
SELECT
    s.store_name,
    p.category,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_stores s ON s.store_id = t.store_id
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY s.store_name, p.category
ORDER BY s.store_name, revenue DESC;

-- Q31. Full three-table JOIN with CTE: top customer per store
WITH store_customer_spend AS (
    SELECT
        s.store_name,
        c.customer_name,
        SUM(t.total_amount) AS spend,
        ROW_NUMBER() OVER (PARTITION BY s.store_id ORDER BY SUM(t.total_amount) DESC) AS rn
    FROM fact_transactions t
    JOIN dim_stores s ON s.store_id = t.store_id
    JOIN dim_customers c ON c.customer_id = t.customer_id
    GROUP BY s.store_id, s.store_name, c.customer_id, c.customer_name
)
SELECT store_name, customer_name, ROUND(spend, 2) AS spend
FROM store_customer_spend
WHERE rn = 1
ORDER BY spend DESC;


-- ============================================================
-- SECTION E — COMBINED / ADVANCED KPIs
-- ============================================================

-- Q32. Quarter-over-quarter revenue growth — CTE + window function
WITH quarterly AS (
    SELECT
        strftime('%Y', transaction_date) || '-Q' ||
        ((CAST(strftime('%m', transaction_date) AS INTEGER) - 1) / 3 + 1) AS quarter,
        SUM(total_amount) AS revenue
    FROM fact_transactions
    GROUP BY quarter
)
SELECT
    quarter,
    ROUND(revenue, 2) AS revenue,
    ROUND((revenue - LAG(revenue) OVER (ORDER BY quarter)) * 100.0
          / LAG(revenue) OVER (ORDER BY quarter), 2) AS qoq_growth_pct
FROM quarterly
ORDER BY quarter;

-- Q33. Full KPI summary in one CTE-chained query
WITH revenue_kpis AS (
    SELECT SUM(total_amount) AS revenue, SUM(profit) AS profit, COUNT(DISTINCT order_id) AS orders
    FROM fact_transactions
),
category_leader AS (
    SELECT p.category, SUM(t.total_amount) AS rev
    FROM fact_transactions t JOIN dim_products p ON p.product_id = t.product_id
    GROUP BY p.category ORDER BY rev DESC LIMIT 1
),
store_leader AS (
    SELECT s.store_name, SUM(t.total_amount) AS rev
    FROM fact_transactions t JOIN dim_stores s ON s.store_id = t.store_id
    GROUP BY s.store_name ORDER BY rev DESC LIMIT 1
)
SELECT
    ROUND(r.revenue, 2)  AS total_revenue,
    ROUND(r.profit, 2)   AS total_profit,
    r.orders              AS total_orders,
    cl.category            AS top_category,
    sl.store_name           AS top_store
FROM revenue_kpis r, category_leader cl, store_leader sl;

-- Q34. Customers who spend above their segment's average — CTE + subquery
WITH segment_avg AS (
    SELECT c.customer_segment, AVG(spend) AS avg_spend FROM (
        SELECT c.customer_id, c.customer_segment, SUM(t.total_amount) AS spend
        FROM fact_transactions t JOIN dim_customers c ON c.customer_id = t.customer_id
        GROUP BY c.customer_id, c.customer_segment
    ) c
    GROUP BY c.customer_segment
),
customer_spend AS (
    SELECT c.customer_id, c.customer_name, c.customer_segment, SUM(t.total_amount) AS spend
    FROM fact_transactions t JOIN dim_customers c ON c.customer_id = t.customer_id
    GROUP BY c.customer_id, c.customer_name, c.customer_segment
)
SELECT cs.customer_name, cs.customer_segment, ROUND(cs.spend, 2) AS spend,
       ROUND(sa.avg_spend, 2) AS segment_avg_spend
FROM customer_spend cs
JOIN segment_avg sa ON sa.customer_segment = cs.customer_segment
WHERE cs.spend > sa.avg_spend
ORDER BY cs.spend DESC
LIMIT 20;

-- Q35. Year-over-year category growth — CTE + window function (LAG partitioned)
WITH yearly_category AS (
    SELECT
        p.category,
        strftime('%Y', t.transaction_date) AS year,
        SUM(t.total_amount) AS revenue
    FROM fact_transactions t
    JOIN dim_products p ON p.product_id = t.product_id
    GROUP BY p.category, year
)
SELECT
    category,
    year,
    ROUND(revenue, 2) AS revenue,
    ROUND((revenue - LAG(revenue) OVER (PARTITION BY category ORDER BY year)) * 100.0
          / LAG(revenue) OVER (PARTITION BY category ORDER BY year), 2) AS yoy_growth_pct
FROM yearly_category
ORDER BY category, year;

-- ============================================================
-- End of file — 35 queries total (Q1–Q35), well over the
-- 30+ requirement, covering JOINs, CTEs, window functions
-- (RANK, ROW_NUMBER, LAG, NTILE, running totals, moving averages)
-- and GROUP BY / HAVING aggregations.
-- ============================================================
