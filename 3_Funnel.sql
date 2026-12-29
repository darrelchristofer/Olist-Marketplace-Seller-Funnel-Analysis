-- ==========================================================================================================================================
-- OLIST MARKETPLACE SELLER FUNNEL ANALYSIS (Funnel) ++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
-- ==========================================================================================================================================

-- 3.1 Where we lose the most potential sellers?
WITH base AS (
    SELECT * FROM lead_funnel
    WHERE first_contact_date BETWEEN '2018-01-01' AND '2018-05-31'  -- cut our lead data
), 
stages AS (
    SELECT 1 AS stage_no, 'Lead' AS stage, COUNT(*) AS total FROM base
    UNION ALL SELECT 2, 'Closed deal',        COUNT(seller_id) FROM base
    UNION ALL SELECT 3, 'First order',        COUNT(*) FROM base WHERE total_orders >= 1
    UNION ALL SELECT 4, 'Repeat orders (2+)', COUNT(*) FROM base WHERE total_orders >= 2  -- 
)
SELECT
    stage,
    total,
    LAG(total) OVER (ORDER BY stage_no) - total                             AS lost_from_previous,
    ROUND(100.0 * total / LAG(total) OVER (ORDER BY stage_no), 1)           AS percentage_of_previous,
    ROUND(100.0 * total / FIRST_VALUE(total) OVER (ORDER BY stage_no), 1)   AS percentage_of_leads
FROM stages
ORDER BY stage_no;


-- 3.2 Which channels bring leads that become sellers?
WITH channels AS (
    SELECT
        origin,
        COUNT(*)                                            AS leads,
        COUNT(seller_id)                                    AS deals,
        SUM(CASE WHEN total_orders >= 1 THEN 1 ELSE 0 END)  AS sellers_with_orders
    FROM lead_funnel
    WHERE first_contact_date BETWEEN '2018-01-01' AND '2018-05-31'
    GROUP BY origin
)
SELECT
    RANK() OVER (ORDER BY 1.0 * deals / leads DESC)     AS rank_no,
    origin,
    leads,
    deals,
    ROUND(100.0 * deals / leads, 1)                     AS lead_to_deal_pct,
    ROUND(100.0 * leads / SUM(leads) OVER (), 1)        AS share_of_leads,
    ROUND(100.0 * deals / SUM(deals) OVER (), 1)        AS share_of_deals,
    sellers_with_orders,
    ROUND(100.0 * sellers_with_orders / deals, 1)       AS deal_to_order_pct
FROM channels
ORDER BY rank_no;


-- 3.3 Is the conversion rate stable from month to month?
WITH monthly AS (
    SELECT
        STRFTIME('%Y-%m', first_contact_date)                                       AS contact_month,
        COUNT(*)                                                                    AS leads,
        SUM(CASE WHEN days_to_deal <= 90 THEN 1 ELSE 0 END)                         AS deals_90_days,
        ROUND(100.0 * SUM(CASE WHEN days_to_deal <= 90 THEN 1 ELSE 0 END) / COUNT(*), 1) AS conversion_pct
    FROM lead_funnel
    WHERE first_contact_date BETWEEN '2018-01-01' AND '2018-05-31'
    GROUP BY contact_month
)
SELECT
    *,
    ROUND(conversion_pct - LAG(conversion_pct) OVER (ORDER BY contact_month), 1)    AS change_in_points
FROM monthly
ORDER BY contact_month;


-- 3.4 Did every channel drop in May, or only some?
WITH channel_month AS (
    SELECT
        origin,
        SUM(CASE WHEN first_contact_date LIKE '2018-04%' THEN 1 ELSE 0 END)                         AS april_leads,
        SUM(CASE WHEN first_contact_date LIKE '2018-04%' AND days_to_deal <= 90 THEN 1 ELSE 0 END)  AS april_deals,
        SUM(CASE WHEN first_contact_date LIKE '2018-05%' THEN 1 ELSE 0 END)                         AS may_leads,
        SUM(CASE WHEN first_contact_date LIKE '2018-05%' AND days_to_deal <= 90 THEN 1 ELSE 0 END)  AS may_deals
    FROM lead_funnel
    GROUP BY origin
)
SELECT
    origin,
    april_leads,
    may_leads,
    ROUND(100.0 * april_deals / april_leads, 1)                                     AS april_pct,
    ROUND(100.0 * may_deals / may_leads, 1)                                         AS may_pct,
    ROUND(100.0 * may_deals / may_leads - 100.0 * april_deals / april_leads, 1)     AS change_in_points
FROM channel_month
WHERE april_leads >= 100 AND may_leads >= 100
ORDER BY change_in_points;


-- 3.5 How long does it take to close a deal?
WITH deal_time AS (
    SELECT
        CASE
            WHEN days_to_deal <= 7  THEN '1. 0-7 days'
            WHEN days_to_deal <= 30 THEN '2. 8-30 days'
            WHEN days_to_deal <= 60 THEN '3. 31-60 days'
            WHEN days_to_deal <= 90 THEN '4. 61-90 days'
            ELSE '5. More than 90 days'
        END AS time_group
    FROM lead_funnel
    WHERE first_contact_date BETWEEN '2018-01-01' AND '2018-05-31'
      AND seller_id IS NOT NULL
)
SELECT
    time_group,
    COUNT(*)                                                                               AS deals,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)                                     AS pct,
    ROUND(100.0 * SUM(COUNT(*)) OVER (ORDER BY time_group) / SUM(COUNT(*)) OVER (), 1)     AS cumulative_pct
FROM deal_time
GROUP BY time_group
ORDER BY time_group;


-- 3.6 What is the median time to close a deal?
WITH sorted AS (
    SELECT
        days_to_deal,
        ROW_NUMBER() OVER (ORDER BY days_to_deal)  AS row_no,
        COUNT(*) OVER ()                           AS total
    FROM lead_funnel
    WHERE first_contact_date BETWEEN '2018-01-01' AND '2018-05-31'
      AND seller_id IS NOT NULL
)
SELECT AVG(days_to_deal) AS median_days_to_deal
FROM sorted
WHERE row_no IN ((total + 1) / 2, (total + 2) / 2);


-- 3.7 How many new sellers get their first order within 90 days?
SELECT
    COUNT(*)                                                                                   AS new_sellers,
    SUM(CASE WHEN days_to_first_order <= 30 THEN 1 ELSE 0 END)                                 AS order_in_30_days,
    SUM(CASE WHEN days_to_first_order <= 90 THEN 1 ELSE 0 END)                                 AS order_in_90_days,
    ROUND(100.0 * SUM(CASE WHEN days_to_first_order <= 30 THEN 1 ELSE 0 END) / COUNT(*), 1)    AS activated_30_days_pct,
    ROUND(100.0 * SUM(CASE WHEN days_to_first_order <= 90 THEN 1 ELSE 0 END) / COUNT(*), 1)    AS activated_90_days_pct
FROM lead_funnel
WHERE won_date < '2018-06-01';


-- 3.8 Which business segments start selling more often?
SELECT
    business_segment,
    COUNT(*)                                                                                   AS new_sellers,
    SUM(CASE WHEN days_to_first_order <= 90 THEN 1 ELSE 0 END)                                 AS order_in_90_days,
    ROUND(100.0 * SUM(CASE WHEN days_to_first_order <= 90 THEN 1 ELSE 0 END) / COUNT(*), 1)    AS activated_pct
FROM lead_funnel
WHERE won_date < '2018-06-01'
GROUP BY business_segment
HAVING COUNT(*) >= 20
ORDER BY activated_pct DESC;