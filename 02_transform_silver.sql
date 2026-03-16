-- =============================================================
-- SILVER LAYER — Transformation Procedures
-- Author: Geethasree Manikonda
-- Description: Transforms bronze raw data into clean silver tables.
--              Applies: type casting, deduplication, null handling,
--              standardisation, derived field calculation, validation.
-- =============================================================

-- -------------------------------------------------------------
-- PROCEDURE: Transform Customers
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE silver.transform_customers()
LANGUAGE plpgsql AS $$
DECLARE
    v_start     TIMESTAMP := CURRENT_TIMESTAMP;
    v_inserted  INT;
    v_rejected  INT := 0;
BEGIN
    RAISE NOTICE 'Transforming silver.customers...';

    TRUNCATE TABLE silver.customers;

    INSERT INTO silver.customers (
        customer_id, first_name, last_name, full_name,
        email, phone, gender, date_of_birth, age, age_group,
        country, city, signup_date, customer_segment,
        source_system, is_valid
    )
    SELECT
        TRIM(customer_id)                               AS customer_id,
        INITCAP(TRIM(first_name))                       AS first_name,
        INITCAP(TRIM(last_name))                        AS last_name,
        INITCAP(TRIM(first_name)) || ' ' ||
            INITCAP(TRIM(last_name))                    AS full_name,
        LOWER(TRIM(email))                              AS email,
        TRIM(phone)                                     AS phone,
        -- Standardise gender values
        CASE
            WHEN UPPER(TRIM(gender)) IN ('F', 'FEMALE', 'W', 'WOMAN') THEN 'Female'
            WHEN UPPER(TRIM(gender)) IN ('M', 'MALE', 'MAN')          THEN 'Male'
            ELSE 'Unknown'
        END                                             AS gender,
        -- Safe date cast
        CASE WHEN date_of_birth ~ '^\d{4}-\d{2}-\d{2}$'
             THEN date_of_birth::DATE ELSE NULL
        END                                             AS date_of_birth,
        -- Age calculation
        CASE WHEN date_of_birth ~ '^\d{4}-\d{2}-\d{2}$'
             THEN DATE_PART('year', AGE(date_of_birth::DATE))::INT
             ELSE NULL
        END                                             AS age,
        -- Age group segmentation
        CASE
            WHEN DATE_PART('year', AGE(date_of_birth::DATE)) < 25 THEN '18-24'
            WHEN DATE_PART('year', AGE(date_of_birth::DATE)) < 35 THEN '25-34'
            WHEN DATE_PART('year', AGE(date_of_birth::DATE)) < 45 THEN '35-44'
            WHEN DATE_PART('year', AGE(date_of_birth::DATE)) < 55 THEN '45-54'
            ELSE '55+'
        END                                             AS age_group,
        INITCAP(TRIM(country))                          AS country,
        INITCAP(TRIM(city))                             AS city,
        CASE WHEN signup_date ~ '^\d{4}-\d{2}-\d{2}$'
             THEN signup_date::DATE ELSE NULL
        END                                             AS signup_date,
        INITCAP(TRIM(customer_segment))                 AS customer_segment,
        raw_source                                      AS source_system,
        -- Validation flag
        CASE
            WHEN customer_id IS NULL OR TRIM(customer_id) = '' THEN FALSE
            WHEN email NOT LIKE '%@%'                          THEN FALSE
            ELSE TRUE
        END                                             AS is_valid
    FROM (
        -- Deduplicate: keep latest record per customer_id
        SELECT DISTINCT ON (customer_id) *
        FROM bronze.crm_customers
        WHERE customer_id IS NOT NULL
        ORDER BY customer_id, ingestion_timestamp DESC
    ) deduped;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    SELECT COUNT(*) INTO v_rejected FROM silver.customers WHERE is_valid = FALSE;
    RAISE NOTICE 'silver.customers: % inserted, % flagged invalid in %ms',
        v_inserted, v_rejected,
        EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Transform Products
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE silver.transform_products()
LANGUAGE plpgsql AS $$
DECLARE
    v_start    TIMESTAMP := CURRENT_TIMESTAMP;
    v_inserted INT;
BEGIN
    RAISE NOTICE 'Transforming silver.products...';

    TRUNCATE TABLE silver.products;

    INSERT INTO silver.products (
        product_id, product_name, category, sub_category,
        unit_price, cost_price, gross_margin_pct,
        stock_quantity, supplier_id, warehouse_location,
        is_active, created_date, source_system
    )
    SELECT
        TRIM(product_id)                                AS product_id,
        TRIM(product_name)                              AS product_name,
        INITCAP(TRIM(category))                         AS category,
        INITCAP(TRIM(sub_category))                     AS sub_category,
        -- Strip currency symbols and cast
        REGEXP_REPLACE(unit_price, '[^0-9.]', '')::NUMERIC(12,2)    AS unit_price,
        REGEXP_REPLACE(cost_price, '[^0-9.]', '')::NUMERIC(12,2)    AS cost_price,
        -- Calculate gross margin %
        CASE
            WHEN REGEXP_REPLACE(unit_price, '[^0-9.]', '')::NUMERIC > 0
            THEN ROUND(
                (REGEXP_REPLACE(unit_price,  '[^0-9.]', '')::NUMERIC -
                 REGEXP_REPLACE(cost_price,  '[^0-9.]', '')::NUMERIC) /
                 REGEXP_REPLACE(unit_price,  '[^0-9.]', '')::NUMERIC * 100, 2)
            ELSE 0
        END                                             AS gross_margin_pct,
        CASE WHEN stock_quantity ~ '^\d+$'
             THEN stock_quantity::INT ELSE 0
        END                                             AS stock_quantity,
        TRIM(supplier_id)                               AS supplier_id,
        TRIM(warehouse_location)                        AS warehouse_location,
        -- Standardise boolean
        CASE WHEN UPPER(TRIM(is_active)) IN ('Y', 'YES', 'TRUE', '1')
             THEN TRUE ELSE FALSE
        END                                             AS is_active,
        CASE WHEN created_date ~ '^\d{4}-\d{2}-\d{2}$'
             THEN created_date::DATE ELSE NULL
        END                                             AS created_date,
        raw_source                                      AS source_system
    FROM (
        SELECT DISTINCT ON (product_id) *
        FROM bronze.erp_products
        WHERE product_id IS NOT NULL
        ORDER BY product_id, ingestion_timestamp DESC
    ) deduped;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    RAISE NOTICE 'silver.products: % rows inserted in %ms',
        v_inserted, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Transform Sales Orders
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE silver.transform_sales_orders()
LANGUAGE plpgsql AS $$
DECLARE
    v_start    TIMESTAMP := CURRENT_TIMESTAMP;
    v_inserted INT;
BEGIN
    RAISE NOTICE 'Transforming silver.sales_orders...';

    TRUNCATE TABLE silver.sales_orders;

    INSERT INTO silver.sales_orders (
        order_id, customer_id, product_id,
        order_date, ship_date, days_to_ship,
        quantity, unit_price, discount_pct,
        discount_amount, gross_revenue, net_revenue,
        sales_rep_id, region, order_status, source_system
    )
    SELECT
        TRIM(order_id)                                  AS order_id,
        TRIM(customer_id)                               AS customer_id,
        TRIM(product_id)                                AS product_id,
        CASE WHEN order_date ~ '^\d{4}-\d{2}-\d{2}$'
             THEN order_date::DATE ELSE NULL END         AS order_date,
        CASE WHEN ship_date ~ '^\d{4}-\d{2}-\d{2}$'
             THEN ship_date::DATE ELSE NULL END          AS ship_date,
        -- Days to ship
        CASE
            WHEN order_date ~ '^\d{4}-\d{2}-\d{2}$'
             AND ship_date  ~ '^\d{4}-\d{2}-\d{2}$'
            THEN (ship_date::DATE - order_date::DATE)
            ELSE NULL
        END                                             AS days_to_ship,
        CASE WHEN quantity ~ '^\d+$'
             THEN quantity::INT ELSE 0 END              AS quantity,
        REGEXP_REPLACE(unit_price, '[^0-9.]', '')::NUMERIC(12,2) AS unit_price,
        -- Normalise discount: handle '10%' and '0.10' formats
        CASE
            WHEN discount LIKE '%\%%'
            THEN REGEXP_REPLACE(discount, '[^0-9.]', '')::NUMERIC(5,2)
            WHEN discount::NUMERIC <= 1
            THEN (discount::NUMERIC * 100)::NUMERIC(5,2)
            ELSE discount::NUMERIC
        END                                             AS discount_pct,
        -- Derived revenue fields
        ROUND(
            REGEXP_REPLACE(unit_price, '[^0-9.]', '')::NUMERIC *
            CASE WHEN quantity ~ '^\d+$' THEN quantity::INT ELSE 0 END *
            CASE
                WHEN discount LIKE '%\%%'
                THEN REGEXP_REPLACE(discount, '[^0-9.]', '')::NUMERIC / 100
                WHEN discount::NUMERIC <= 1
                THEN discount::NUMERIC
                ELSE discount::NUMERIC / 100
            END, 2)                                     AS discount_amount,
        ROUND(
            REGEXP_REPLACE(unit_price, '[^0-9.]', '')::NUMERIC *
            CASE WHEN quantity ~ '^\d+$' THEN quantity::INT ELSE 0 END, 2)
                                                        AS gross_revenue,
        ROUND(
            REGEXP_REPLACE(unit_price, '[^0-9.]', '')::NUMERIC *
            CASE WHEN quantity ~ '^\d+$' THEN quantity::INT ELSE 0 END *
            (1 - CASE
                WHEN discount LIKE '%\%%'
                THEN REGEXP_REPLACE(discount, '[^0-9.]', '')::NUMERIC / 100
                WHEN discount::NUMERIC <= 1
                THEN discount::NUMERIC
                ELSE discount::NUMERIC / 100
                 END), 2)                               AS net_revenue,
        TRIM(sales_rep_id)                              AS sales_rep_id,
        INITCAP(TRIM(region))                           AS region,
        INITCAP(TRIM(order_status))                     AS order_status,
        raw_source                                      AS source_system
    FROM (
        SELECT DISTINCT ON (order_id) *
        FROM bronze.erp_sales_orders
        WHERE order_id IS NOT NULL
        ORDER BY order_id, ingestion_timestamp DESC
    ) deduped;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    RAISE NOTICE 'silver.sales_orders: % rows inserted in %ms',
        v_inserted, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
END;
$$;


-- -------------------------------------------------------------
-- MASTER SILVER TRANSFORM PROCEDURE
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE silver.transform_all()
LANGUAGE plpgsql AS $$
DECLARE
    v_start TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE 'SILVER LAYER TRANSFORMATION STARTED: %', v_start;
    RAISE NOTICE '========================================';

    CALL silver.transform_customers();
    CALL silver.transform_products();
    CALL silver.transform_sales_orders();

    RAISE NOTICE '========================================';
    RAISE NOTICE 'SILVER LAYER COMPLETE — Total time: %ms',
        EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
    RAISE NOTICE '========================================';
END;
$$;
