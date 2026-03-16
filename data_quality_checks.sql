-- =============================================================
-- DATA QUALITY CHECKS
-- Author: Geethasree Manikonda
-- Description: Validation queries to check data integrity
--              across all three layers. Run after each pipeline load.
-- =============================================================

-- -------------------------------------------------------------
-- BRONZE LAYER CHECKS
-- -------------------------------------------------------------

-- Check 1: Row counts per bronze table
SELECT 'bronze.crm_customers'  AS table_name, COUNT(*) AS row_count FROM bronze.crm_customers
UNION ALL
SELECT 'bronze.erp_products',   COUNT(*) FROM bronze.erp_products
UNION ALL
SELECT 'bronze.erp_sales_orders', COUNT(*) FROM bronze.erp_sales_orders;

-- Check 2: Null customer IDs in bronze
SELECT COUNT(*) AS null_customer_ids
FROM bronze.crm_customers
WHERE customer_id IS NULL OR TRIM(customer_id) = '';

-- Check 3: Duplicate order IDs in bronze
SELECT order_id, COUNT(*) AS duplicates
FROM bronze.erp_sales_orders
GROUP BY order_id
HAVING COUNT(*) > 1;


-- -------------------------------------------------------------
-- SILVER LAYER CHECKS
-- -------------------------------------------------------------

-- Check 4: Invalid email addresses flagged
SELECT customer_id, email, is_valid
FROM silver.customers
WHERE is_valid = FALSE;

-- Check 5: Negative revenue or prices
SELECT order_id, net_revenue, gross_revenue, unit_price
FROM silver.sales_orders
WHERE net_revenue < 0 OR unit_price < 0;

-- Check 6: Orders with no matching customer in silver
SELECT o.order_id, o.customer_id
FROM silver.sales_orders o
LEFT JOIN silver.customers c USING (customer_id)
WHERE c.customer_id IS NULL;

-- Check 7: Products with margin > 100% or < 0%
SELECT product_id, product_name, unit_price, cost_price, gross_margin_pct
FROM silver.products
WHERE gross_margin_pct > 100 OR gross_margin_pct < 0;

-- Check 8: Ship date before order date
SELECT order_id, order_date, ship_date, days_to_ship
FROM silver.sales_orders
WHERE days_to_ship < 0;


-- -------------------------------------------------------------
-- GOLD LAYER CHECKS
-- -------------------------------------------------------------

-- Check 9: Fact rows with no matching customer dimension (orphans)
SELECT COUNT(*) AS orphan_fact_rows
FROM gold.fact_sales
WHERE customer_key IS NULL;

-- Check 10: Fact rows with no matching product dimension
SELECT COUNT(*) AS orphan_product_rows
FROM gold.fact_sales
WHERE product_key IS NULL;

-- Check 11: Revenue reconciliation — silver vs gold
SELECT
    'Silver Net Revenue' AS source,
    ROUND(SUM(net_revenue), 2) AS total
FROM silver.sales_orders
WHERE order_status != 'Cancelled'
UNION ALL
SELECT
    'Gold Net Revenue',
    ROUND(SUM(net_revenue), 2)
FROM gold.fact_sales;

-- Check 12: Date dimension coverage
SELECT
    MIN(full_date) AS earliest_date,
    MAX(full_date) AS latest_date,
    COUNT(*)       AS total_days
FROM gold.dim_date;

-- Check 13: Gold fact row count vs silver (excluding cancelled)
SELECT
    (SELECT COUNT(*) FROM silver.sales_orders WHERE order_status != 'Cancelled') AS silver_rows,
    (SELECT COUNT(*) FROM gold.fact_sales)                                        AS gold_rows,
    (SELECT COUNT(*) FROM silver.sales_orders WHERE order_status != 'Cancelled')
    - (SELECT COUNT(*) FROM gold.fact_sales)                                      AS difference;

-- Check 14: Summary — all layer counts at a glance
SELECT layer, table_name, row_count FROM (
    SELECT 'Bronze' AS layer, 'crm_customers'    AS table_name, COUNT(*) AS row_count FROM bronze.crm_customers     UNION ALL
    SELECT 'Bronze',          'erp_products',                   COUNT(*) FROM bronze.erp_products                   UNION ALL
    SELECT 'Bronze',          'erp_sales_orders',               COUNT(*) FROM bronze.erp_sales_orders               UNION ALL
    SELECT 'Silver',          'customers',                      COUNT(*) FROM silver.customers                       UNION ALL
    SELECT 'Silver',          'products',                       COUNT(*) FROM silver.products                        UNION ALL
    SELECT 'Silver',          'sales_orders',                   COUNT(*) FROM silver.sales_orders                    UNION ALL
    SELECT 'Gold',            'dim_customer',                   COUNT(*) FROM gold.dim_customer                      UNION ALL
    SELECT 'Gold',            'dim_product',                    COUNT(*) FROM gold.dim_product                       UNION ALL
    SELECT 'Gold',            'dim_date',                       COUNT(*) FROM gold.dim_date                          UNION ALL
    SELECT 'Gold',            'fact_sales',                     COUNT(*) FROM gold.fact_sales
) counts
ORDER BY layer, table_name;
