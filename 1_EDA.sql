-- ==========================================================================================================================================
-- OLIST MARKETPLACE SELLER FUNNEL ANALYSIS (EDA) +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
-- ==========================================================================================================================================

-- 1.1 How big are each of our table?
SELECT 'leads' AS table_name, COUNT(*) AS total_rows 
FROM leads
	UNION ALL SELECT 'deals',                COUNT(*) FROM deals
	UNION ALL SELECT 'sellers',              COUNT(*) FROM sellers
	UNION ALL SELECT 'orders',               COUNT(*) FROM orders
	UNION ALL SELECT 'order_items',          COUNT(*) FROM order_items
	UNION ALL SELECT 'products',             COUNT(*) FROM products
	UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation
	UNION ALL SELECT 'payments',             COUNT(*) FROM payments
	UNION ALL SELECT 'reviews',              COUNT(*) FROM reviews
	UNION ALL SELECT 'customers',            COUNT(*) FROM customers;


-- 1.2 Which period does the data cover?
SELECT 'leads' AS table_name, DATE(MIN(first_contact_date)) AS first_date, DATE(MAX(first_contact_date)) AS last_date 
FROM leads
	UNION ALL
		SELECT 'deals', DATE(MIN(won_date)), DATE(MAX(won_date)) 
		FROM deals
	UNION ALL
		SELECT 'orders', DATE(MIN(order_purchase_timestamp)), DATE(MAX(order_purchase_timestamp))
		FROM orders;


-- 1.3 How many leads, deals, and orders do we have each month?
WITH events AS (
    SELECT STRFTIME('%Y-%m', first_contact_date) AS month, 'lead' AS event 
	FROM leads
		UNION ALL
			SELECT STRFTIME('%Y-%m', won_date), 'deal' 
			FROM deals
		UNION ALL
			SELECT STRFTIME('%Y-%m', order_purchase_timestamp), 'order' 
			FROM orders
)
SELECT
    month,
    SUM(CASE WHEN event = 'lead'  THEN 1 ELSE 0 END) AS leads,
    SUM(CASE WHEN event = 'deal'  THEN 1 ELSE 0 END) AS deals,
    SUM(CASE WHEN event = 'order' THEN 1 ELSE 0 END) AS orders
FROM events
GROUP BY month
ORDER BY month;


-- 1.4 Which channels bring the leads?
SELECT
    origin,
    COUNT(*)                                                       AS total_leads,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM leads), 1)      AS percentage
FROM leads
GROUP BY origin
ORDER BY total_leads DESC;


-- 1.5 What do the new sellers want to sell?
SELECT
    business_segment,
    COUNT(*)                                                       AS total_deals,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM deals), 1)      AS percentage
FROM deals
GROUP BY business_segment
ORDER BY total_deals DESC
LIMIT 10;


-- 1.6 How many orders and how much sales do we have?
SELECT
    COUNT(*)                                             AS total_rows,
    COUNT(DISTINCT order_id)                             AS total_orders,
    COUNT(DISTINCT seller_id)                            AS total_sellers,
    ROUND(SUM(price), 2)                                 AS total_sales,
    ROUND(SUM(price) / COUNT(DISTINCT order_id), 2)      AS sales_per_order
FROM order_items;


-- 1.7 What is the status of the orders?
SELECT
    order_status,
    COUNT(*)                                                       AS total_orders,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 2)     AS pct
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;