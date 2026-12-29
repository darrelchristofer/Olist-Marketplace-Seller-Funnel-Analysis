-- ==========================================================================================================================================
-- OLIST MARKETPLACE SELLER FUNNEL ANALYSIS (RFMP) ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
-- ==========================================================================================================================================
-- R = Recency:   days since the last order (fewer is better)
-- F = Frequency: number of orders
-- M = Monetary:  total sales
-- P = Product:   number of product categories sold (our own definition)
DROP VIEW IF EXISTS seller_rfmp;

-- 5.1 Give every seller four scores and one segment
CREATE VIEW seller_rfmp AS
WITH valid_orders AS (
    SELECT * FROM seller_orders
    WHERE order_status NOT IN ('canceled', 'unavailable')
      AND order_purchase_timestamp < '2018-09-01'
),
categories AS (
    SELECT oi.seller_id, COUNT(DISTINCT p.product_category_name) AS categories
    FROM order_items AS oi
    JOIN valid_orders AS v ON v.seller_id = oi.seller_id AND v.order_id = oi.order_id
    JOIN products AS p     ON p.product_id = oi.product_id
    GROUP BY oi.seller_id
),
metrics AS (
    SELECT
        v.seller_id,
        CAST(JULIANDAY('2018-09-01') - JULIANDAY(DATE(MAX(v.order_purchase_timestamp))) AS INTEGER)  AS recency_days,
        CAST(JULIANDAY('2018-09-01') - JULIANDAY(DATE(MIN(v.order_purchase_timestamp))) AS INTEGER)  AS days_since_first_order,
        COUNT(*)          AS frequency,
        SUM(v.sales)      AS monetary,
        c.categories
    FROM valid_orders AS v
    JOIN categories AS c ON c.seller_id = v.seller_id
    GROUP BY v.seller_id, c.categories
),
scores AS (
    SELECT
        *,
        MIN(5, 1 + CAST(5 * PERCENT_RANK() OVER (ORDER BY recency_days DESC) AS INTEGER)) AS r_score,
        MIN(5, 1 + CAST(5 * PERCENT_RANK() OVER (ORDER BY frequency) AS INTEGER))         AS f_score,
        MIN(5, 1 + CAST(5 * PERCENT_RANK() OVER (ORDER BY monetary) AS INTEGER))          AS m_score,
        MIN(5, 1 + CAST(5 * PERCENT_RANK() OVER (ORDER BY categories) AS INTEGER))        AS p_score
    FROM metrics
)
SELECT
    s.*,
    CASE WHEN d.seller_id IS NULL THEN 0 ELSE 1 END AS from_funnel,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4        THEN '1. Top sellers'
        WHEN days_since_first_order <= 90                          THEN '2. New sellers'
        WHEN r_score >= 3                                          THEN '3. Regular sellers'
        WHEN f_score >= 4 OR m_score >= 4                          THEN '4. At risk'
        ELSE                                                            '5. Inactive'
    END AS segment
FROM scores AS s
LEFT JOIN deals AS d ON d.seller_id = s.seller_id;


-- 5.2 Look at the result
SELECT * FROM seller_rfmp ORDER BY monetary DESC LIMIT 10;


-- 5.3 What does each score mean?
SELECT 'Recency (days)' AS metric, r_score AS score, COUNT(*) AS sellers, MIN(recency_days) AS lowest, MAX(recency_days) AS highest FROM seller_rfmp GROUP BY r_score
UNION ALL
SELECT 'Frequency (orders)', f_score, COUNT(*), MIN(frequency), MAX(frequency) FROM seller_rfmp GROUP BY f_score
UNION ALL
SELECT 'Monetary (sales)', m_score, COUNT(*), ROUND(MIN(monetary)), ROUND(MAX(monetary)) FROM seller_rfmp GROUP BY m_score
UNION ALL
SELECT 'Product (categories)', p_score, COUNT(*), MIN(categories), MAX(categories) FROM seller_rfmp GROUP BY p_score;


-- 5.4 How big is each segment, and how much does it sell?
SELECT
    segment,
    COUNT(*)                                                      AS sellers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)            AS pct_of_sellers,
    ROUND(SUM(monetary))                                          AS sales,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)  AS pct_of_sales,
    ROUND(AVG(recency_days))                                      AS avg_recency_days,
    ROUND(AVG(frequency), 1)                                      AS avg_orders,
    ROUND(AVG(monetary))                                          AS avg_sales,
    ROUND(AVG(categories), 1)                                     AS avg_categories,
    SUM(from_funnel)                                              AS sellers_from_funnel
FROM seller_rfmp
GROUP BY segment
ORDER BY segment;


-- 5.5 Which at-risk sellers should we contact first?
SELECT seller_id, recency_days, frequency, ROUND(monetary) AS sales, categories, r_score, f_score, m_score, p_score
FROM seller_rfmp
WHERE segment = '4. At risk'
ORDER BY monetary DESC
LIMIT 20;


-- 5.6 How much of the sales comes from a few sellers?
WITH ranked AS (
    SELECT monetary, NTILE(10) OVER (ORDER BY monetary DESC) AS sales_group
    FROM seller_rfmp
)
SELECT
    sales_group,
    COUNT(*)                                                                                             AS sellers,
    ROUND(SUM(monetary))                                                                                 AS sales,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)                                         AS pct_of_sales,
    ROUND(100.0 * SUM(SUM(monetary)) OVER (ORDER BY sales_group) / SUM(SUM(monetary)) OVER (), 1)        AS cumulative_pct
FROM ranked
GROUP BY sales_group
ORDER BY sales_group;