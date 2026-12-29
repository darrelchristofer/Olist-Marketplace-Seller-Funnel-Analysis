-- ==========================================================================================================================================
-- OLIST MARKETPLACE SELLER FUNNEL ANALYSIS (Cohort) ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
-- ==========================================================================================================================================

-- 4.1 After a deal, how many sellers are active each month?
WITH cohorts AS (
    SELECT
        STRFTIME('%Y-%m', won_date)                AS deal_month,
        COUNT(*)                                   AS new_sellers,
        8 - STRFTIME('%m', won_date)               AS last_month
    FROM deals
    WHERE won_date >= '2018-01-01' AND won_date < '2018-08-01'
    GROUP BY deal_month
),
active AS (
    SELECT deal_month, month_no, COUNT(*) AS sellers
    FROM seller_monthly_activity
    GROUP BY deal_month, month_no
)
SELECT
    c.deal_month,
    c.new_sellers,
    ROUND(100.0 * SUM(CASE WHEN a.month_no = 0 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) AS month_0,
    CASE WHEN c.last_month >= 1 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 1 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_1,
    CASE WHEN c.last_month >= 2 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 2 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_2,
    CASE WHEN c.last_month >= 3 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 3 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_3,
    CASE WHEN c.last_month >= 4 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 4 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_4,
    CASE WHEN c.last_month >= 5 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 5 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_5,
    CASE WHEN c.last_month >= 6 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 6 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_6,
    CASE WHEN c.last_month >= 7 THEN ROUND(100.0 * SUM(CASE WHEN a.month_no = 7 THEN a.sellers ELSE 0 END) / c.new_sellers, 1) END AS month_7
FROM cohorts AS c
LEFT JOIN active AS a ON a.deal_month = c.deal_month
GROUP BY c.deal_month, c.new_sellers, c.last_month
ORDER BY c.deal_month;


-- 4.2 How fast do new sellers get their FIRST order?
WITH RECURSIVE months (month_no) AS (
    SELECT 0
    UNION ALL
    SELECT month_no + 1 FROM months WHERE month_no < 7
),
cohorts AS (
    SELECT STRFTIME('%Y-%m', won_date) AS deal_month, COUNT(*) AS new_sellers, 8 - STRFTIME('%m', won_date) AS last_month
    FROM deals
    WHERE won_date >= '2018-01-01' AND won_date < '2018-08-01'
    GROUP BY deal_month
),
first_active AS (
    SELECT seller_id, deal_month, MIN(month_no) AS first_month_no
    FROM seller_monthly_activity
    GROUP BY seller_id, deal_month
),
started AS (
    SELECT c.deal_month, c.new_sellers, m.month_no, COUNT(f.seller_id) AS sellers_started
    FROM cohorts AS c
    JOIN months AS m ON m.month_no <= c.last_month
    LEFT JOIN first_active AS f ON f.deal_month = c.deal_month AND f.first_month_no <= m.month_no
    GROUP BY c.deal_month, c.new_sellers, m.month_no
)
SELECT
    deal_month,
    new_sellers,
    MAX(CASE WHEN month_no = 0 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_0,
    MAX(CASE WHEN month_no = 1 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_1,
    MAX(CASE WHEN month_no = 2 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_2,
    MAX(CASE WHEN month_no = 3 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_3,
    MAX(CASE WHEN month_no = 4 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_4,
    MAX(CASE WHEN month_no = 5 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_5,
    MAX(CASE WHEN month_no = 6 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_6,
    MAX(CASE WHEN month_no = 7 THEN ROUND(100.0 * sellers_started / new_sellers, 1) END) AS month_7
FROM started
GROUP BY deal_month, new_sellers
ORDER BY deal_month;


-- 4.3 After the first order, do sellers keep selling? (retention)
WITH RECURSIVE months (month_no) AS (
    SELECT 0
    UNION ALL
    SELECT month_no + 1 FROM months WHERE month_no < 6
),
first_order AS (
    SELECT seller_id, MIN(active_month) AS first_month
    FROM seller_monthly_activity
    GROUP BY seller_id
),
grid AS (
    SELECT
        f.seller_id,
        m.month_no,
        STRFTIME('%Y-%m', DATE(f.first_month || '-01', '+' || m.month_no || ' months')) AS active_month
    FROM first_order AS f
    CROSS JOIN months AS m
)
SELECT
    g.month_no,
    COUNT(*)                                          AS sellers_observed,
    COUNT(a.seller_id)                                AS sellers_active,
    ROUND(100.0 * COUNT(a.seller_id) / COUNT(*), 1)   AS retention_pct
FROM grid AS g
LEFT JOIN seller_monthly_activity AS a
       ON a.seller_id = g.seller_id AND a.active_month = g.active_month
WHERE g.active_month <= '2018-08'
GROUP BY g.month_no
ORDER BY g.month_no;


-- 4.4 How much does each cohort sell over time?
WITH cohorts AS (
    SELECT STRFTIME('%Y-%m', won_date) AS deal_month, COUNT(*) AS new_sellers
    FROM deals
    WHERE won_date >= '2018-01-01' AND won_date < '2018-06-01'
    GROUP BY deal_month
),
monthly_sales AS (
    SELECT deal_month, active_month, month_no, COUNT(*) AS active_sellers, SUM(sales) AS sales
    FROM seller_monthly_activity
    WHERE active_month <= '2018-08'
    GROUP BY deal_month, active_month, month_no
)
SELECT
    c.deal_month,
    c.new_sellers,
    s.month_no,
    s.active_sellers,
    ROUND(s.sales)                                                                        AS sales,
    ROUND(SUM(s.sales) OVER (PARTITION BY c.deal_month ORDER BY s.month_no))              AS cumulative_sales,
    ROUND(SUM(s.sales) OVER (PARTITION BY c.deal_month ORDER BY s.month_no)
          / c.new_sellers)                                                                AS cumulative_per_new_seller
FROM cohorts AS c
JOIN monthly_sales AS s ON s.deal_month = c.deal_month
ORDER BY c.deal_month, s.month_no;


-- 4.5 How much does one top seller change the result?
WITH seller_sales AS (
    SELECT deal_month, seller_id, SUM(sales) AS sales
    FROM seller_monthly_activity
    WHERE deal_month BETWEEN '2018-01' AND '2018-05' AND active_month <= '2018-08'
    GROUP BY deal_month, seller_id
)
SELECT
    deal_month,
    COUNT(*)                                       AS sellers_with_orders,
    ROUND(SUM(sales))                              AS total_sales,
    ROUND(MAX(sales))                              AS top_seller_sales,
    ROUND(100.0 * MAX(sales) / SUM(sales), 1)      AS top_seller_share_pct
FROM seller_sales
GROUP BY deal_month
ORDER BY deal_month;