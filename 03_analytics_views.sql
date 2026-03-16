-- =============================================================
-- GOLD LAYER — Analytics Views & Business Queries
-- Author: Geethasree Manikonda
-- Description: Pre-built views and queries for common business
--              reporting use cases. Ready for Power BI / Tableau.
-- =============================================================

-- =============================================================
-- VIEWS — Reusable analytics layers
-- =============================================================

-- -------------------------------------------------------------
-- VIEW: Monthly Revenue Summary
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW gold.v_monthly_revenue AS
SELECT
    d.year,
    d.month_number,
    d.month_name,
    d.quarter,
    d.quarter_name,
    COUNT(DISTINCT f.order_id)          AS total_orders,
    SUM(f.quantity)                     AS total_units_sold,
    ROUND(SUM(f.gross_revenue), 2)      AS gross_revenue,
    ROUND(SUM(f.net_revenue), 2)        AS net_revenue,
    ROUND(SUM(f.gross_profit), 2)       AS gross_profit,
    ROUND(AVG(f.gross_profit_margin), 2) AS avg_profit_margin_pct,
    ROUND(AVG(f.net_revenue), 2)        AS avg_order_value,
    ROUND(SUM(f.discount_amount), 2)    AS total_discounts_given
FROM gold.fact_sales f
JOIN gold.dim_date d ON f.order_date_key = d.date_key
GROUP BY d.year, d.month_number, d.month_name, d.quarter, d.quarter_name
ORDER BY d.year, d.month_number;


-- -------------------------------------------------------------
-- VIEW: Sales by Product & Category
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW gold.v_product_performance AS
SELECT
    p.category,
    p.sub_category,
    p.product_name,
    p.price_tier,
    COUNT(DISTINCT f.order_id)          AS total_orders,
    SUM(f.quantity)                     AS total_units_sold,
    ROUND(SUM(f.net_revenue), 2)        AS net_revenue,
    ROUND(SUM(f.gross_profit), 2)       AS gross_profit,
    ROUND(AVG(f.gross_profit_margin), 2) AS avg_margin_pct,
    ROUND(AVG(f.discount_pct), 2)       AS avg_discount_pct,
    RANK() OVER (ORDER BY SUM(f.net_revenue) DESC) AS revenue_rank
FROM gold.fact_sales f
JOIN gold.dim_product p ON f.product_key = p.product_key
GROUP BY p.category, p.sub_category, p.product_name, p.price_tier
ORDER BY net_revenue DESC;


-- -------------------------------------------------------------
-- VIEW: Customer Analytics (RFM-ready)
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW gold.v_customer_analytics AS
SELECT
    c.customer_id,
    c.full_name,
    c.customer_segment,
    c.age_group,
    c.country,
    c.city,
    c.tenure_months,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    SUM(f.quantity)                         AS total_units,
    ROUND(SUM(f.net_revenue), 2)            AS lifetime_value,
    ROUND(AVG(f.net_revenue), 2)            AS avg_order_value,
    MAX(d.full_date)                        AS last_order_date,
    MIN(d.full_date)                        AS first_order_date,
    CURRENT_DATE - MAX(d.full_date)         AS days_since_last_order,
    -- RFM components
    NTILE(5) OVER (ORDER BY MAX(d.full_date) DESC)          AS recency_score,
    NTILE(5) OVER (ORDER BY COUNT(DISTINCT f.order_id) ASC) AS frequency_score,
    NTILE(5) OVER (ORDER BY SUM(f.net_revenue) ASC)         AS monetary_score
FROM gold.fact_sales f
JOIN gold.dim_customer c ON f.customer_key = c.customer_key
JOIN gold.dim_date d     ON f.order_date_key = d.date_key
GROUP BY c.customer_id, c.full_name, c.customer_segment,
         c.age_group, c.country, c.city, c.tenure_months;


-- -------------------------------------------------------------
-- VIEW: Regional Sales Performance
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW gold.v_regional_performance AS
SELECT
    r.region_name,
    r.region_group,
    d.year,
    d.quarter_name,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    COUNT(DISTINCT f.customer_key)          AS unique_customers,
    ROUND(SUM(f.net_revenue), 2)            AS net_revenue,
    ROUND(SUM(f.gross_profit), 2)           AS gross_profit,
    ROUND(AVG(f.gross_profit_margin), 2)    AS avg_margin_pct,
    ROUND(AVG(f.days_to_ship), 1)           AS avg_days_to_ship
FROM gold.fact_sales f
JOIN gold.dim_region r ON f.region_key  = r.region_key
JOIN gold.dim_date   d ON f.order_date_key = d.date_key
GROUP BY r.region_name, r.region_group, d.year, d.quarter_name
ORDER BY d.year, d.quarter_name, net_revenue DESC;


-- -------------------------------------------------------------
-- VIEW: Sales Rep Leaderboard
-- -------------------------------------------------------------
CREATE OR REPLACE VIEW gold.v_sales_rep_performance AS
SELECT
    sr.rep_name,
    sr.region,
    sr.department,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    SUM(f.quantity)                         AS total_units_sold,
    ROUND(SUM(f.net_revenue), 2)            AS net_revenue,
    ROUND(SUM(f.gross_profit), 2)           AS gross_profit,
    ROUND(AVG(f.discount_pct), 2)           AS avg_discount_pct,
    ROUND(AVG(f.net_revenue), 2)            AS avg_deal_size,
    RANK() OVER (ORDER BY SUM(f.net_revenue) DESC) AS revenue_rank
FROM gold.fact_sales f
JOIN gold.dim_sales_rep sr ON f.rep_key = sr.rep_key
GROUP BY sr.rep_name, sr.region, sr.department
ORDER BY net_revenue DESC;


-- =============================================================
-- AD-HOC ANALYTICS QUERIES
-- =============================================================

-- -------------------------------------------------------------
-- QUERY 1: Year-over-Year Revenue Growth
-- -------------------------------------------------------------
/*
SELECT
    year,
    ROUND(SUM(net_revenue), 2)                          AS total_revenue,
    LAG(ROUND(SUM(net_revenue), 2)) OVER (ORDER BY year) AS prev_year_revenue,
    ROUND(
        (SUM(net_revenue) - LAG(SUM(net_revenue)) OVER (ORDER BY year))
        / NULLIF(LAG(SUM(net_revenue)) OVER (ORDER BY year), 0) * 100, 2
    )                                                    AS yoy_growth_pct
FROM gold.v_monthly_revenue
GROUP BY year
ORDER BY year;
*/

-- -------------------------------------------------------------
-- QUERY 2: Top 5 Products by Revenue per Quarter
-- -------------------------------------------------------------
/*
SELECT *
FROM (
    SELECT
        d.quarter_name,
        d.year,
        p.product_name,
        ROUND(SUM(f.net_revenue), 2) AS net_revenue,
        RANK() OVER (
            PARTITION BY d.year, d.quarter_name
            ORDER BY SUM(f.net_revenue) DESC
        ) AS rank
    FROM gold.fact_sales f
    JOIN gold.dim_date    d ON f.order_date_key = d.date_key
    JOIN gold.dim_product p ON f.product_key    = p.product_key
    GROUP BY d.quarter_name, d.year, p.product_name
) ranked
WHERE rank <= 5
ORDER BY year, quarter_name, rank;
*/

-- -------------------------------------------------------------
-- QUERY 3: Customer Segmentation by Lifetime Value
-- -------------------------------------------------------------
/*
SELECT
    customer_segment,
    COUNT(*)                                AS customer_count,
    ROUND(AVG(lifetime_value), 2)           AS avg_ltv,
    ROUND(SUM(lifetime_value), 2)           AS total_revenue,
    ROUND(AVG(total_orders), 2)             AS avg_orders_per_customer,
    ROUND(AVG(days_since_last_order), 0)    AS avg_days_since_last_order
FROM gold.v_customer_analytics
JOIN gold.dim_customer USING (customer_id)
GROUP BY customer_segment
ORDER BY avg_ltv DESC;
*/

-- -------------------------------------------------------------
-- QUERY 4: Discount Impact Analysis
-- -------------------------------------------------------------
/*
SELECT
    p.category,
    CASE
        WHEN f.discount_pct = 0          THEN 'No Discount'
        WHEN f.discount_pct BETWEEN 1 AND 9  THEN '1-9%'
        WHEN f.discount_pct BETWEEN 10 AND 19 THEN '10-19%'
        ELSE '20%+'
    END                                     AS discount_band,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    ROUND(SUM(f.net_revenue), 2)            AS net_revenue,
    ROUND(AVG(f.gross_profit_margin), 2)    AS avg_margin_pct,
    ROUND(SUM(f.discount_amount), 2)        AS total_discount_given
FROM gold.fact_sales f
JOIN gold.dim_product p ON f.product_key = p.product_key
GROUP BY p.category, discount_band
ORDER BY p.category, discount_band;
*/

-- -------------------------------------------------------------
-- QUERY 5: Shipping Performance by Region
-- -------------------------------------------------------------
/*
SELECT
    r.region_name,
    COUNT(*)                                AS total_orders,
    ROUND(AVG(f.days_to_ship), 1)          AS avg_days_to_ship,
    COUNT(CASE WHEN f.days_to_ship <= 3 THEN 1 END) AS shipped_in_3days,
    ROUND(COUNT(CASE WHEN f.days_to_ship <= 3 THEN 1 END)::NUMERIC
          / COUNT(*) * 100, 1)             AS pct_on_time
FROM gold.fact_sales f
JOIN gold.dim_region r ON f.region_key = r.region_key
WHERE f.days_to_ship IS NOT NULL
GROUP BY r.region_name
ORDER BY avg_days_to_ship;
*/
