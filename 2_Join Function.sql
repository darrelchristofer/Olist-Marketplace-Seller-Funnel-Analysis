-- ==========================================================================================================================================
-- OLIST MARKETPLACE SELLER FUNNEL ANALYSIS (Join Funcition) ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
-- ==========================================================================================================================================

-- 2.1 Create Index and Drop View
CREATE INDEX IF NOT EXISTS idx_leads_mql     ON leads (mql_id);
CREATE INDEX IF NOT EXISTS idx_deals_mql     ON deals (mql_id);
CREATE INDEX IF NOT EXISTS idx_deals_seller  ON deals (seller_id);
CREATE INDEX IF NOT EXISTS idx_items_seller  ON order_items (seller_id);
CREATE INDEX IF NOT EXISTS idx_items_order   ON order_items (order_id);
CREATE INDEX IF NOT EXISTS idx_orders_order  ON orders (order_id);

DROP VIEW IF EXISTS lead_funnel;
DROP VIEW IF EXISTS seller_monthly_activity;
DROP VIEW IF EXISTS seller_orders;


-- 2.2 Create View for: One row = one order from one seller
CREATE VIEW seller_orders AS
SELECT
    oi.seller_id,
    oi.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    SUM(oi.price)       AS sales
FROM order_items AS oi
JOIN orders AS o ON o.order_id = oi.order_id
GROUP BY oi.seller_id, oi.order_id;


-- 2.3 Create View for: One row = one lead, from the first contact until the orders
CREATE VIEW lead_funnel AS
WITH order_summary AS (
    SELECT
        seller_id,
        MIN(order_purchase_timestamp)  AS first_order_at,
        COUNT(*)                       AS total_orders,
        SUM(sales)                     AS total_sales
    FROM seller_orders
    GROUP BY seller_id
)
SELECT
    l.mql_id,
    l.first_contact_date,
    l.origin,
    d.seller_id,
    d.won_date,
    d.business_segment,
    d.lead_type,
    CAST(JULIANDAY(DATE(d.won_date)) - JULIANDAY(DATE(l.first_contact_date)) AS INTEGER)  AS days_to_deal,
    s.first_order_at,
    CAST(JULIANDAY(DATE(s.first_order_at)) - JULIANDAY(DATE(d.won_date)) AS INTEGER)      AS days_to_first_order,
    COALESCE(s.total_orders, 0)                                                           AS total_orders,
    COALESCE(s.total_sales, 0)                                                            AS total_sales
FROM leads AS l
LEFT JOIN deals AS d          ON d.mql_id = l.mql_id
LEFT JOIN order_summary AS s  ON s.seller_id = d.seller_id;


-- 2.4 Create View for: One row = one new seller in one month with orders
CREATE VIEW seller_monthly_activity AS
SELECT
    d.seller_id,
    STRFTIME('%Y-%m', d.won_date)                   AS deal_month,
    STRFTIME('%Y-%m', so.order_purchase_timestamp)  AS active_month,
    (STRFTIME('%Y', so.order_purchase_timestamp) - STRFTIME('%Y', d.won_date)) * 12
      + STRFTIME('%m', so.order_purchase_timestamp) - STRFTIME('%m', d.won_date)  AS month_no,
    COUNT(*)                                        AS orders,
    SUM(so.sales)                                   AS sales
FROM deals AS d
JOIN seller_orders AS so ON so.seller_id = d.seller_id
GROUP BY d.seller_id, deal_month, active_month, month_no;


-- 2.5 Check the result
-- Expected: 8000, 8000, 842, 380
SELECT
    COUNT(*)                                             AS total_rows,
    COUNT(DISTINCT mql_id)                               AS unique_leads,
    COUNT(seller_id)                                     AS deals,
    SUM(CASE WHEN total_orders >= 1 THEN 1 ELSE 0 END)   AS sellers_with_orders
FROM lead_funnel;