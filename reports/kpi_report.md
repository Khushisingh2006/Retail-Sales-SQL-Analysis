# Retail Sales SQL Analysis — KPI Report

Generated from `database/retail_sales.db` — 35 queries executed.


## Q1. Total revenue, profit, and profit margin

```sql
SELECT
    ROUND(SUM(total_amount), 2) AS total_revenue,
    ROUND(SUM(profit), 2)        AS total_profit,
    ROUND(SUM(profit) * 100.0 / SUM(total_amount), 2) AS profit_margin_pct
FROM fact_transactions;
```

|   total_revenue |   total_profit |   profit_margin_pct |
|----------------:|---------------:|--------------------:|
|  509,010,448.23 | 147,321,724.04 |               28.94 |

*(1 row(s) returned)*


## Q2. Total orders and average order value

```sql
SELECT
    COUNT(DISTINCT order_id)                          AS total_orders,
    ROUND(SUM(total_amount) * 1.0 / COUNT(DISTINCT order_id), 2) AS avg_order_value
FROM fact_transactions;
```

|   total_orders |   avg_order_value |
|---------------:|------------------:|
|      17,334.00 |         29,364.86 |

*(1 row(s) returned)*


## Q3. Revenue by year (JOIN not needed, pure aggregation)

```sql
SELECT
    strftime('%Y', transaction_date) AS year,
    ROUND(SUM(total_amount), 2) AS revenue,
    ROUND(SUM(profit), 2) AS profit
FROM fact_transactions
GROUP BY year
ORDER BY year;
```

|   year |        revenue |        profit |
|-------:|---------------:|--------------:|
|   2022 | 168,876,477.31 | 48,707,994.77 |
|   2023 | 169,116,334.14 | 48,849,059.82 |
|   2024 | 171,017,636.78 | 49,764,669.45 |

*(3 row(s) returned)*


## Q4. Monthly revenue trend

```sql
SELECT
    strftime('%Y-%m', transaction_date) AS month,
    ROUND(SUM(total_amount), 2) AS revenue
FROM fact_transactions
GROUP BY month
ORDER BY month;
```

| month   |       revenue |
|:--------|--------------:|
| 2022-01 | 14,553,624.26 |
| 2022-02 | 12,961,611.11 |
| 2022-03 | 14,420,964.89 |
| 2022-04 | 14,384,578.68 |
| 2022-05 | 14,516,574.91 |
| 2022-06 | 13,580,228.27 |
| 2022-07 | 12,863,792.97 |
| 2022-08 | 13,991,849.55 |
| 2022-09 | 13,571,700.41 |
| 2022-10 | 16,142,671.96 |

*(36 row(s) returned, showing first 10)*


## Q5. Monthly revenue growth % (window function: LAG)

```sql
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
```

| month   |       revenue |   prev_month_revenue |   mom_growth_pct |
|:--------|--------------:|---------------------:|-----------------:|
| 2022-01 | 14,553,624.26 |               nan    |           nan    |
| 2022-02 | 12,961,611.11 |        14,553,624.26 |           -10.94 |
| 2022-03 | 14,420,964.89 |        12,961,611.11 |            11.26 |
| 2022-04 | 14,384,578.68 |        14,420,964.89 |            -0.25 |
| 2022-05 | 14,516,574.91 |        14,384,578.68 |             0.92 |
| 2022-06 | 13,580,228.27 |        14,516,574.91 |            -6.45 |
| 2022-07 | 12,863,792.97 |        13,580,228.27 |            -5.28 |
| 2022-08 | 13,991,849.55 |        12,863,792.97 |             8.77 |
| 2022-09 | 13,571,700.41 |        13,991,849.55 |            -3.00 |
| 2022-10 | 16,142,671.96 |        13,571,700.41 |            18.94 |

*(36 row(s) returned, showing first 10)*


## Q6. Running (cumulative) revenue total by month — window function

```sql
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
```

| month   |       revenue |   cumulative_revenue |
|:--------|--------------:|---------------------:|
| 2022-01 | 14,553,624.26 |        14,553,624.26 |
| 2022-02 | 12,961,611.11 |        27,515,235.37 |
| 2022-03 | 14,420,964.89 |        41,936,200.26 |
| 2022-04 | 14,384,578.68 |        56,320,778.94 |
| 2022-05 | 14,516,574.91 |        70,837,353.85 |
| 2022-06 | 13,580,228.27 |        84,417,582.12 |
| 2022-07 | 12,863,792.97 |        97,281,375.09 |
| 2022-08 | 13,991,849.55 |       111,273,224.64 |
| 2022-09 | 13,571,700.41 |       124,844,925.05 |
| 2022-10 | 16,142,671.96 |       140,987,597.01 |

*(36 row(s) returned, showing first 10)*


## Q7. 3-month moving average of revenue — window function

```sql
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
```

| month   |       revenue |   moving_avg_3mo |
|:--------|--------------:|-----------------:|
| 2022-01 | 14,553,624.26 |    14,553,624.26 |
| 2022-02 | 12,961,611.11 |    13,757,617.68 |
| 2022-03 | 14,420,964.89 |    13,978,733.42 |
| 2022-04 | 14,384,578.68 |    13,922,384.89 |
| 2022-05 | 14,516,574.91 |    14,440,706.16 |
| 2022-06 | 13,580,228.27 |    14,160,460.62 |
| 2022-07 | 12,863,792.97 |    13,653,532.05 |
| 2022-08 | 13,991,849.55 |    13,478,623.60 |
| 2022-09 | 13,571,700.41 |    13,475,780.98 |
| 2022-10 | 16,142,671.96 |    14,568,740.64 |

*(36 row(s) returned, showing first 10)*


## Q8. Revenue by payment mode

```sql
SELECT payment_mode,
       COUNT(*) AS transactions,
       ROUND(SUM(total_amount), 2) AS revenue
FROM fact_transactions
GROUP BY payment_mode
ORDER BY revenue DESC;
```

| payment_mode   |   transactions |        revenue |
|:---------------|---------------:|---------------:|
| UPI            |          16721 | 161,410,785.72 |
| Credit Card    |          11371 | 110,068,223.22 |
| Cash           |           9462 |  95,249,864.94 |
| Debit Card     |           9273 |  93,057,580.78 |
| Net Banking    |           5173 |  49,223,993.57 |

*(5 row(s) returned)*


## Q9. Revenue by sales channel (Online vs In-Store)

```sql
SELECT channel,
       COUNT(*) AS transactions,
       ROUND(SUM(total_amount), 2) AS revenue,
       ROUND(AVG(total_amount), 2) AS avg_transaction_value
FROM fact_transactions
GROUP BY channel
ORDER BY revenue DESC;
```

| channel   |   transactions |        revenue |   avg_transaction_value |
|:----------|---------------:|---------------:|------------------------:|
| In-Store  |          32394 | 320,245,050.28 |                9,885.94 |
| Online    |          19606 | 188,765,397.95 |                9,627.94 |

*(2 row(s) returned)*


## Q10. Discount impact: revenue lost to discounts by month

```sql
SELECT
    strftime('%Y-%m', transaction_date) AS month,
    ROUND(SUM(discount_amount), 2) AS total_discount_given,
    ROUND(SUM(total_amount), 2) AS net_revenue,
    ROUND(SUM(discount_amount) * 100.0 / (SUM(total_amount) + SUM(discount_amount)), 2) AS discount_rate_pct
FROM fact_transactions
GROUP BY month
ORDER BY month;
```

| month   |   total_discount_given |   net_revenue |   discount_rate_pct |
|:--------|-----------------------:|--------------:|--------------------:|
| 2022-01 |           1,243,141.83 | 14,553,624.26 |                7.87 |
| 2022-02 |           1,173,166.92 | 12,961,611.11 |                8.30 |
| 2022-03 |           1,167,488.78 | 14,420,964.89 |                7.49 |
| 2022-04 |           1,152,507.39 | 14,384,578.68 |                7.42 |
| 2022-05 |           1,244,139.02 | 14,516,574.91 |                7.89 |
| 2022-06 |           1,166,555.65 | 13,580,228.27 |                7.91 |
| 2022-07 |           1,043,585.74 | 12,863,792.97 |                7.50 |
| 2022-08 |           1,104,784.06 | 13,991,849.55 |                7.32 |
| 2022-09 |           1,076,992.85 | 13,571,700.41 |                7.35 |
| 2022-10 |           1,343,809.45 | 16,142,671.96 |                7.68 |

*(36 row(s) returned, showing first 10)*


## Q11. Top 10 products by revenue (JOIN)

```sql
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
```

| product_name      | category    |   units_sold |       revenue |
|:------------------|:------------|-------------:|--------------:|
| Nimbus Camera     | Electronics |         1320 | 54,452,666.57 |
| Meadow Laptop     | Electronics |          847 | 40,540,142.33 |
| Cobalt Speaker    | Electronics |         1057 | 37,026,029.65 |
| Meadow Smartwatch | Electronics |         1742 | 31,288,090.09 |
| Vertex Camera     | Electronics |          672 | 25,926,635.59 |
| Zentra Smartphone | Electronics |          733 | 20,968,508.45 |
| Nimbus Speaker    | Electronics |          325 | 16,066,083.22 |
| Prime Router      | Electronics |          397 | 13,047,568.32 |
| Nova Earbuds      | Electronics |          245 | 11,071,566.24 |
| Urbano Yoga Mat   | Sports      |          971 |  9,641,224.40 |

*(10 row(s) returned)*


## Q12. Revenue and profit by category (JOIN + aggregation)

```sql
SELECT
    p.category,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    ROUND(SUM(t.profit), 2) AS profit,
    ROUND(SUM(t.profit) * 100.0 / SUM(t.total_amount), 2) AS margin_pct
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.category
ORDER BY revenue DESC;
```

| category       |        revenue |        profit |   margin_pct |
|:---------------|---------------:|--------------:|-------------:|
| Electronics    | 345,764,151.38 | 99,848,603.91 |        28.88 |
| Home & Kitchen |  58,978,333.88 | 17,176,833.26 |        29.12 |
| Sports         |  53,143,991.99 | 15,257,816.18 |        28.71 |
| Fashion        |  28,103,762.28 |  8,009,241.02 |        28.50 |
| Beauty         |  12,224,541.41 |  3,902,035.61 |        31.92 |
| Grocery        |   7,127,537.15 |  2,094,027.91 |        29.38 |
| Stationery     |   3,668,130.14 |  1,033,166.15 |        28.17 |

*(7 row(s) returned)*


## Q13. Sub-category performance within each category (JOIN)

```sql
SELECT
    p.category,
    p.sub_category,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    COUNT(*) AS transactions
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.category, p.sub_category
ORDER BY p.category, revenue DESC;
```

| category    | sub_category   |       revenue |   transactions |
|:------------|:---------------|--------------:|---------------:|
| Beauty      | Makeup Kit     |  4,911,435.54 |           2354 |
| Beauty      | Perfume        |  2,313,366.68 |            870 |
| Beauty      | Trimmer        |  2,173,587.10 |           1505 |
| Beauty      | Face Wash      |  1,164,298.05 |            669 |
| Beauty      | Skincare Kit   |  1,087,325.18 |            768 |
| Beauty      | Hair Dryer     |    332,403.00 |            156 |
| Beauty      | Shampoo        |    242,125.86 |            316 |
| Electronics | Camera         | 80,724,883.01 |           1456 |
| Electronics | Speaker        | 60,472,492.90 |           1132 |
| Electronics | Laptop         | 57,249,441.77 |           1010 |

*(57 row(s) returned, showing first 10)*


## Q14. Rank products within each category by revenue — window function (RANK)

```sql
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
```

| category   | product_name        |      revenue |   rank_in_category |
|:-----------|:--------------------|-------------:|-------------------:|
| Beauty     | Meadow Makeup Kit   | 2,908,709.54 |                  1 |
| Beauty     | Nimbus Makeup Kit   | 1,273,874.16 |                  2 |
| Beauty     | Craftly Trimmer     | 1,202,022.34 |                  3 |
| Beauty     | Everest Perfume     | 1,061,558.14 |                  4 |
| Beauty     | Prime Trimmer       |   907,174.10 |                  5 |
| Beauty     | Prime Perfume       |   889,563.31 |                  6 |
| Beauty     | Nimbus Skincare Kit |   842,416.40 |                  7 |
| Beauty     | Prime Face Wash     |   654,308.90 |                  8 |
| Beauty     | Urbano Face Wash    |   506,493.43 |                  9 |
| Beauty     | Cobalt Makeup Kit   |   454,679.21 |                 10 |

*(195 row(s) returned, showing first 10)*


## Q15. Top-selling product per category (using ROW_NUMBER, filtered to rank 1)

```sql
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
```

| category       | product_name              |       revenue |
|:---------------|:--------------------------|--------------:|
| Electronics    | Nimbus Camera             | 54,452,666.57 |
| Sports         | Urbano Yoga Mat           |  9,641,224.40 |
| Home & Kitchen | Vertex LED Bulb           |  6,072,356.93 |
| Fashion        | Nova Kurti                |  4,504,885.75 |
| Beauty         | Meadow Makeup Kit         |  2,908,709.54 |
| Grocery        | Meadow Dry Fruits         |  1,448,348.70 |
| Stationery     | Meadow Backpack Organizer |    650,343.02 |

*(7 row(s) returned)*


## Q16. Products with declining month-over-month sales — CTE + window function

```sql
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
```

| product_name          | month   |    revenue |   prev_revenue |
|:----------------------|:--------|-----------:|---------------:|
| Cobalt Atta           | 2024-12 |   4,658.79 |       9,209.24 |
| Cobalt Cricket Bat    | 2024-12 |   2,687.05 |       8,535.32 |
| Cobalt Curtains       | 2024-12 |   6,701.84 |      10,797.40 |
| Cobalt Cycling Helmet | 2024-12 | 198,772.89 |     318,742.35 |
| Cobalt Desk Lamp      | 2024-12 |   9,600.38 |      13,020.32 |
| Cobalt Formal Shirt   | 2024-12 |   5,245.15 |       8,741.91 |
| Cobalt Green Tea      | 2024-12 |  26,203.34 |      39,837.09 |
| Cobalt Jeans          | 2024-12 |  35,062.28 |      35,607.37 |
| Cobalt Makeup Kit     | 2024-12 |  16,565.64 |      20,388.50 |
| Cobalt Running Shoes  | 2024-12 |  13,079.62 |      15,909.96 |

*(20 row(s) returned, showing first 10)*


## Q17. Products never returned/discounted heavily — HAVING clause

```sql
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
```

| product_name      |   avg_discount_pct |   revenue |
|:------------------|-------------------:|----------:|
| Vertex Headphones |               0.00 | 31,297.88 |
| Everest Kurti     |               3.75 |  9,970.73 |
| Cobalt Treadmill  |               0.00 |  6,997.55 |
| Nimbus Hair Dryer |               0.00 |    139.55 |

*(4 row(s) returned)*


## Q18. Average unit economics by category (price, cost, margin)

```sql
SELECT
    p.category,
    ROUND(AVG(p.unit_price), 2) AS avg_price,
    ROUND(AVG(p.unit_cost), 2) AS avg_cost,
    ROUND(AVG(p.unit_price - p.unit_cost) * 100.0 / AVG(p.unit_price), 2) AS avg_margin_pct
FROM dim_products p
GROUP BY p.category
ORDER BY avg_margin_pct DESC;
```

| category       |   avg_price |   avg_cost |   avg_margin_pct |
|:---------------|------------:|-----------:|-----------------:|
| Grocery        |      605.38 |     390.49 |            35.50 |
| Beauty         |    1,361.22 |     883.78 |            35.07 |
| Stationery     |      892.85 |     586.29 |            34.33 |
| Home & Kitchen |    5,948.52 |   3,965.74 |            33.33 |
| Electronics    |   28,878.71 |  19,314.97 |            33.12 |
| Sports         |    7,430.91 |   4,989.43 |            32.86 |
| Fashion        |    2,315.83 |   1,563.07 |            32.51 |

*(7 row(s) returned)*


## Q19. Units sold vs revenue efficiency (revenue per unit) by product

```sql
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
```

| product_name   |   units_sold |       revenue |   revenue_per_unit |
|:---------------|-------------:|--------------:|-------------------:|
| Nimbus Speaker |          325 | 16,066,083.22 |          49,434.10 |
| Vertex Earbuds |            1 |     49,175.92 |          49,175.92 |
| Nova Speaker   |           24 |  1,165,887.98 |          48,578.67 |
| Meadow Laptop  |          847 | 40,540,142.33 |          47,863.21 |
| Craftly Router |          129 |  6,086,249.32 |          47,180.23 |
| Nova Earbuds   |          245 | 11,071,566.24 |          45,190.07 |
| Meadow Tablet  |          182 |  7,879,222.09 |          43,292.43 |
| Nimbus Camera  |         1320 | 54,452,666.57 |          41,252.02 |
| Vertex Camera  |          672 | 25,926,635.59 |          38,581.30 |
| Urbano Speaker |          168 |  6,214,492.05 |          36,991.02 |

*(10 row(s) returned)*


## Q20. Bottom 10 products by revenue (underperformers)

```sql
SELECT
    p.product_name,
    p.category,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY revenue ASC
LIMIT 10;
```

| product_name         | category   |   revenue |
|:---------------------|:-----------|----------:|
| Nimbus Hair Dryer    | Beauty     |    139.55 |
| Everest Notebook Set | Stationery |  1,439.46 |
| Urbano Snacks Pack   | Grocery    |  2,180.75 |
| Nova Basmati Rice    | Grocery    |  3,392.54 |
| Craftly Face Wash    | Beauty     |  3,495.72 |
| Everest Dry Fruits   | Grocery    |  4,161.26 |
| Craftly Basmati Rice | Grocery    |  4,979.09 |
| Zentra Notebook Set  | Stationery |  6,274.36 |
| Cobalt Treadmill     | Sports     |  6,997.55 |
| Meadow Jacket        | Fashion    |  7,755.48 |

*(10 row(s) returned)*


## Q21. Top 10 customers by lifetime spend (JOIN)

```sql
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
```

| customer_name   | customer_segment   |   orders |   lifetime_spend |
|:----------------|:-------------------|---------:|-----------------:|
| Riya Verma      | Gold               |       94 |     1,465,148.91 |
| Karan Iyer      | Platinum           |      121 |     1,464,234.33 |
| Aadhya Kumar    | Regular            |      136 |     1,264,005.03 |
| Kabir Patel     | Gold               |      140 |     1,245,541.83 |
| Vivaan Singh    | Regular            |       83 |     1,234,953.63 |
| Neha Iyer       | Silver             |       95 |     1,071,421.62 |
| Aarav Bose      | Regular            |       89 |     1,060,107.63 |
| Rohan Bose      | Regular            |       89 |     1,058,650.68 |
| Anjali Verma    | Platinum           |      121 |     1,047,613.84 |
| Kiara Verma     | Regular            |      113 |     1,039,390.99 |

*(10 row(s) returned)*


## Q22. Revenue and average order value by customer segment

```sql
SELECT
    c.customer_segment,
    COUNT(DISTINCT c.customer_id) AS customers,
    ROUND(SUM(t.total_amount), 2) AS revenue,
    ROUND(SUM(t.total_amount) / COUNT(DISTINCT t.order_id), 2) AS avg_order_value
FROM fact_transactions t
JOIN dim_customers c ON c.customer_id = t.customer_id
GROUP BY c.customer_segment
ORDER BY revenue DESC;
```

| customer_segment   |   customers |        revenue |   avg_order_value |
|:-------------------|------------:|---------------:|------------------:|
| Regular            |        1547 | 231,884,105.82 |         15,914.08 |
| Silver             |         995 | 142,396,919.10 |         13,114.47 |
| Gold               |         621 |  96,634,315.08 |         11,797.62 |
| Platinum           |         242 |  38,095,108.23 |         10,865.69 |

*(4 row(s) returned)*


## Q23. Customer purchase frequency ranking — window function (NTILE for quartiles)

```sql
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
```

| customer_name   |   order_count |   total_spend |   spend_quartile |
|:----------------|--------------:|--------------:|-----------------:|
| Riya Verma      |            94 |  1,465,148.91 |                1 |
| Karan Iyer      |           121 |  1,464,234.33 |                1 |
| Aadhya Kumar    |           136 |  1,264,005.03 |                1 |
| Kabir Patel     |           140 |  1,245,541.83 |                1 |
| Vivaan Singh    |            83 |  1,234,953.63 |                1 |
| Neha Iyer       |            95 |  1,071,421.62 |                1 |
| Aarav Bose      |            89 |  1,060,107.63 |                1 |
| Rohan Bose      |            89 |  1,058,650.68 |                1 |
| Anjali Verma    |           121 |  1,047,613.84 |                1 |
| Kiara Verma     |           113 |  1,039,390.99 |                1 |

*(3405 row(s) returned, showing first 10)*


## Q24. Repeat customers vs one-time buyers

```sql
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
```

| buyer_type      |   customers |
|:----------------|------------:|
| One-time buyer  |         385 |
| Repeat customer |        3020 |

*(2 row(s) returned)*


## Q25. Average days between signup and first purchase — JOIN + date math

```sql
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
```

|   customer_id | customer_name   | signup_date   | first_purchase_date   |   days_to_first_purchase |
|--------------:|:----------------|:--------------|:----------------------|-------------------------:|
|          1278 | Rohan Agarwal   | 2019-01-19    | 2024-12-26            |                     2168 |
|          3070 | Kiara Kumar     | 2019-01-21    | 2024-09-30            |                     2079 |
|          3436 | Aman Verma      | 2019-01-23    | 2024-09-16            |                     2063 |
|          2948 | Riya Malhotra   | 2019-04-30    | 2024-12-19            |                     2060 |
|          2988 | Rahul Reddy     | 2019-01-03    | 2024-06-24            |                     1999 |
|          3728 | Arjun Bhatt     | 2019-05-24    | 2024-10-22            |                     1978 |
|          2198 | Pooja Verma     | 2019-02-04    | 2024-06-27            |                     1970 |
|          2263 | Aditya Sharma   | 2019-02-10    | 2024-06-12            |                     1949 |
|          1018 | Arjun Rao       | 2019-06-19    | 2024-09-03            |                     1903 |
|          2032 | Saanvi Sharma   | 2019-09-07    | 2024-11-12            |                     1893 |

*(15 row(s) returned, showing first 10)*


## Q26. Revenue by customer city and state (JOIN + aggregation)

```sql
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
```

| state          | city      |   customers |       revenue |
|:---------------|:----------|------------:|--------------:|
| Karnataka      | Bengaluru |         249 | 40,941,515.11 |
| Gujarat        | Ahmedabad |         229 | 37,719,547.87 |
| Maharashtra    | Pune      |         233 | 37,008,339.65 |
| Kerala         | Kochi     |         229 | 35,422,819.44 |
| Maharashtra    | Mumbai    |         208 | 35,110,913.85 |
| Telangana      | Hyderabad |         249 | 34,783,640.35 |
| West Bengal    | Kolkata   |         250 | 33,526,519.77 |
| Madhya Pradesh | Indore    |         204 | 33,365,942.97 |
| Uttar Pradesh  | Lucknow   |         220 | 33,047,655.01 |
| Maharashtra    | Nagpur    |         244 | 32,191,122.93 |

*(15 row(s) returned, showing first 10)*


## Q27. Revenue by store (JOIN)

```sql
SELECT
    s.store_name,
    s.region,
    COUNT(*) AS transactions,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_stores s ON s.store_id = t.store_id
GROUP BY s.store_id, s.store_name, s.region
ORDER BY revenue DESC;
```

| store_name           | region   |   transactions |       revenue |
|:---------------------|:---------|---------------:|--------------:|
| Lucknow Mall Outlet  | North    |           2080 | 22,232,974.57 |
| Bengaluru Express    | South    |           2161 | 22,220,749.72 |
| Chennai High Street  | South    |           2119 | 22,176,259.68 |
| Ahmedabad Flagship   | West     |           2071 | 22,165,241.92 |
| Kolkata Mall Outlet  | East     |           2137 | 21,899,947.44 |
| Kochi Express        | South    |           2086 | 21,868,348.26 |
| Gurugram High Street | North    |           2129 | 21,646,276.26 |
| Indore Flagship      | Central  |           2084 | 21,017,641.47 |
| Hyderabad Flagship   | South    |           2138 | 20,948,184.16 |
| Jaipur Flagship      | North    |           2026 | 20,786,358.62 |

*(25 row(s) returned, showing first 10)*


## Q28. Revenue by region, ranked — window function

```sql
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
```

| region   |        revenue |   region_rank |   pct_of_total_revenue |
|:---------|---------------:|--------------:|-----------------------:|
| South    | 164,745,468.19 |             1 |                  32.37 |
| North    | 144,949,143.70 |             2 |                  28.48 |
| West     |  97,608,401.75 |             3 |                  19.18 |
| Central  |  59,921,230.45 |             4 |                  11.77 |
| East     |  41,786,204.14 |             5 |                   8.21 |

*(5 row(s) returned)*


## Q29. Best-performing store type by average transaction value

```sql
SELECT
    s.store_type,
    COUNT(*) AS transactions,
    ROUND(AVG(t.total_amount), 2) AS avg_transaction_value,
    ROUND(SUM(t.total_amount), 2) AS total_revenue
FROM fact_transactions t
JOIN dim_stores s ON s.store_id = t.store_id
GROUP BY s.store_type
ORDER BY avg_transaction_value DESC;
```

| store_type   |   transactions |   avg_transaction_value |   total_revenue |
|:-------------|---------------:|------------------------:|----------------:|
| High Street  |          10388 |                9,983.79 |  103,711,661.30 |
| Mall Outlet  |          10457 |                9,961.49 |  104,167,255.61 |
| Express      |          12471 |                9,764.14 |  121,768,642.39 |
| Flagship     |          18684 |                9,599.81 |  179,362,888.93 |

*(4 row(s) returned)*


## Q30. Three-table JOIN: top category per store

```sql
SELECT
    s.store_name,
    p.category,
    ROUND(SUM(t.total_amount), 2) AS revenue
FROM fact_transactions t
JOIN dim_stores s ON s.store_id = t.store_id
JOIN dim_products p ON p.product_id = t.product_id
GROUP BY s.store_name, p.category
ORDER BY s.store_name, revenue DESC;
```

| store_name         | category       |       revenue |
|:-------------------|:---------------|--------------:|
| Ahmedabad Flagship | Electronics    | 15,759,056.48 |
| Ahmedabad Flagship | Home & Kitchen |  2,165,160.57 |
| Ahmedabad Flagship | Sports         |  2,040,089.10 |
| Ahmedabad Flagship | Fashion        |  1,213,725.65 |
| Ahmedabad Flagship | Beauty         |    545,617.16 |
| Ahmedabad Flagship | Grocery        |    268,371.15 |
| Ahmedabad Flagship | Stationery     |    173,221.81 |
| Bengaluru Express  | Electronics    | 15,342,269.69 |
| Bengaluru Express  | Home & Kitchen |  2,504,098.44 |
| Bengaluru Express  | Sports         |  2,333,643.77 |

*(154 row(s) returned, showing first 10)*


## Q31. Full three-table JOIN with CTE: top customer per store

```sql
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
```

| store_name           | customer_name   |      spend |
|:---------------------|:----------------|-----------:|
| Mumbai Express       | Saanvi Kapoor   | 366,584.83 |
| Delhi Flagship       | Ayaan Iyer      | 306,766.33 |
| Lucknow Mall Outlet  | Kabir Patel     | 292,695.73 |
| Ahmedabad Flagship   | Vikram Joshi    | 274,748.32 |
| Gurugram High Street | Aarav Rao       | 273,338.72 |
| Indore Flagship      | Advait Mehta    | 251,611.55 |
| Kochi Express        | Ayaan Malhotra  | 248,007.14 |
| Hyderabad Flagship   | Pooja Joshi     | 241,507.19 |
| Mumbai Express       | Simran Kumar    | 236,591.04 |
| Chennai High Street  | Aarav Bose      | 234,743.42 |

*(25 row(s) returned, showing first 10)*


## Q32. Quarter-over-quarter revenue growth — CTE + window function

```sql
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
```

| quarter   |       revenue |   qoq_growth_pct |
|:----------|--------------:|-----------------:|
| 2022-Q1   | 41,936,200.26 |           nan    |
| 2022-Q2   | 42,481,381.86 |             1.30 |
| 2022-Q3   | 40,427,342.93 |            -4.84 |
| 2022-Q4   | 44,031,552.26 |             8.92 |
| 2023-Q1   | 42,322,391.96 |            -3.88 |
| 2023-Q2   | 41,337,015.62 |            -2.33 |
| 2023-Q3   | 42,383,347.87 |             2.53 |
| 2023-Q4   | 43,073,578.69 |             1.63 |
| 2024-Q1   | 41,556,351.30 |            -3.52 |
| 2024-Q2   | 41,279,091.48 |            -0.67 |

*(12 row(s) returned, showing first 10)*


## Q33. Full KPI summary in one CTE-chained query

```sql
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
```

|   total_revenue |   total_profit |   total_orders | top_category   | top_store     |
|----------------:|---------------:|---------------:|:---------------|:--------------|
|  509,010,448.23 | 147,321,724.04 |          17334 | Electronics    | Kochi Express |

*(1 row(s) returned)*


## Q34. Customers who spend above their segment's average — CTE + subquery

```sql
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
```

| customer_name   | customer_segment   |        spend |   segment_avg_spend |
|:----------------|:-------------------|-------------:|--------------------:|
| Riya Verma      | Gold               | 1,465,148.91 |          155,610.81 |
| Karan Iyer      | Platinum           | 1,464,234.33 |          157,417.80 |
| Aadhya Kumar    | Regular            | 1,264,005.03 |          149,892.76 |
| Kabir Patel     | Gold               | 1,245,541.83 |          155,610.81 |
| Vivaan Singh    | Regular            | 1,234,953.63 |          149,892.76 |
| Neha Iyer       | Silver             | 1,071,421.62 |          143,112.48 |
| Aarav Bose      | Regular            | 1,060,107.63 |          149,892.76 |
| Rohan Bose      | Regular            | 1,058,650.68 |          149,892.76 |
| Anjali Verma    | Platinum           | 1,047,613.84 |          157,417.80 |
| Kiara Verma     | Regular            | 1,039,390.99 |          149,892.76 |

*(20 row(s) returned, showing first 10)*


## Q35. Year-over-year category growth — CTE + window function (LAG partitioned)

```sql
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
```

| category    |   year |        revenue |   yoy_growth_pct |
|:------------|-------:|---------------:|-----------------:|
| Beauty      |   2022 |   3,998,565.56 |           nan    |
| Beauty      |   2023 |   4,102,579.55 |             2.60 |
| Beauty      |   2024 |   4,123,396.30 |             0.51 |
| Electronics |   2022 | 114,779,130.33 |           nan    |
| Electronics |   2023 | 115,016,602.84 |             0.21 |
| Electronics |   2024 | 115,968,418.21 |             0.83 |
| Fashion     |   2022 |   9,601,979.89 |           nan    |
| Fashion     |   2023 |   9,177,883.51 |            -4.42 |
| Fashion     |   2024 |   9,323,898.88 |             1.59 |
| Grocery     |   2022 |   2,388,032.92 |           nan    |

*(21 row(s) returned, showing first 10)*
