-- =============================================================
-- GOLD LAYER — Load Dimensions and Fact Tables
-- Author: Geethasree Manikonda
-- Description: Populates gold star schema from silver clean data.
--              Builds date spine, derives business metrics,
--              and loads the fact_sales table with all FK lookups.
-- =============================================================

-- -------------------------------------------------------------
-- PROCEDURE: Populate dim_date (date spine 2020–2030)
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_dim_date(
    p_start DATE DEFAULT '2020-01-01',
    p_end   DATE DEFAULT '2030-12-31'
)
LANGUAGE plpgsql AS $$
DECLARE
    v_date  DATE := p_start;
    v_count INT  := 0;
BEGIN
    RAISE NOTICE 'Building dim_date from % to %...', p_start, p_end;

    DELETE FROM gold.dim_date
    WHERE full_date BETWEEN p_start AND p_end;

    WHILE v_date <= p_end LOOP
        INSERT INTO gold.dim_date (
            date_key, full_date, day_of_week, day_name,
            day_of_month, day_of_year, week_of_year,
            month_number, month_name, month_short,
            quarter, quarter_name, year,
            is_weekend, is_month_end, is_quarter_end, is_year_end
        )
        VALUES (
            TO_CHAR(v_date, 'YYYYMMDD')::INT,
            v_date,
            EXTRACT(DOW  FROM v_date)::INT,
            TO_CHAR(v_date, 'Day'),
            EXTRACT(DAY  FROM v_date)::INT,
            EXTRACT(DOY  FROM v_date)::INT,
            EXTRACT(WEEK FROM v_date)::INT,
            EXTRACT(MONTH FROM v_date)::INT,
            TO_CHAR(v_date, 'Month'),
            TO_CHAR(v_date, 'Mon'),
            EXTRACT(QUARTER FROM v_date)::INT,
            'Q' || EXTRACT(QUARTER FROM v_date)::TEXT,
            EXTRACT(YEAR FROM v_date)::INT,
            EXTRACT(DOW FROM v_date) IN (0, 6),
            v_date = DATE_TRUNC('month', v_date) + INTERVAL '1 month' - INTERVAL '1 day',
            v_date = DATE_TRUNC('quarter', v_date) + INTERVAL '3 months' - INTERVAL '1 day',
            v_date = DATE_TRUNC('year', v_date) + INTERVAL '1 year' - INTERVAL '1 day'
        )
        ON CONFLICT (date_key) DO NOTHING;

        v_date  := v_date + 1;
        v_count := v_count + 1;
    END LOOP;

    RAISE NOTICE 'dim_date loaded: % rows', v_count;
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load dim_customer from silver
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_dim_customer()
LANGUAGE plpgsql AS $$
DECLARE
    v_start    TIMESTAMP := CURRENT_TIMESTAMP;
    v_inserted INT;
    v_updated  INT;
BEGIN
    RAISE NOTICE 'Loading gold.dim_customer...';

    -- Upsert: insert new, update existing
    INSERT INTO gold.dim_customer (
        customer_key, customer_id, full_name, email,
        gender, age, age_group, country, city,
        customer_segment, signup_date, signup_year, signup_month,
        tenure_months, dw_updated_at
    )
    SELECT
        s.customer_key,
        s.customer_id,
        s.full_name,
        s.email,
        s.gender,
        s.age,
        s.age_group,
        s.country,
        s.city,
        s.customer_segment,
        s.signup_date,
        EXTRACT(YEAR  FROM s.signup_date)::INT      AS signup_year,
        EXTRACT(MONTH FROM s.signup_date)::INT      AS signup_month,
        CASE WHEN s.signup_date IS NOT NULL
             THEN (DATE_PART('year',  AGE(s.signup_date)) * 12 +
                   DATE_PART('month', AGE(s.signup_date)))::INT
             ELSE NULL
        END                                         AS tenure_months,
        CURRENT_TIMESTAMP
    FROM silver.customers s
    WHERE s.is_valid = TRUE
    ON CONFLICT (customer_id) DO UPDATE SET
        full_name        = EXCLUDED.full_name,
        email            = EXCLUDED.email,
        age              = EXCLUDED.age,
        tenure_months    = EXCLUDED.tenure_months,
        dw_updated_at    = CURRENT_TIMESTAMP;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    RAISE NOTICE 'dim_customer: % rows upserted in %ms',
        v_inserted, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load dim_product from silver
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_dim_product()
LANGUAGE plpgsql AS $$
DECLARE
    v_start    TIMESTAMP := CURRENT_TIMESTAMP;
    v_inserted INT;
BEGIN
    RAISE NOTICE 'Loading gold.dim_product...';

    INSERT INTO gold.dim_product (
        product_key, product_id, product_name, category, sub_category,
        unit_price, cost_price, gross_margin_pct, price_tier,
        is_active, warehouse_location
    )
    SELECT
        product_key,
        product_id,
        product_name,
        category,
        sub_category,
        unit_price,
        cost_price,
        gross_margin_pct,
        -- Price tier classification
        CASE
            WHEN unit_price < 50    THEN 'Budget'
            WHEN unit_price < 300   THEN 'Mid-Range'
            ELSE 'Premium'
        END                         AS price_tier,
        is_active,
        warehouse_location
    FROM silver.products
    ON CONFLICT (product_id) DO UPDATE SET
        unit_price       = EXCLUDED.unit_price,
        gross_margin_pct = EXCLUDED.gross_margin_pct,
        price_tier       = EXCLUDED.price_tier,
        is_active        = EXCLUDED.is_active,
        dw_updated_at    = CURRENT_TIMESTAMP;

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    RAISE NOTICE 'dim_product: % rows upserted in %ms',
        v_inserted, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load dim_region from silver orders
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_dim_region()
LANGUAGE plpgsql AS $$
BEGIN
    RAISE NOTICE 'Loading gold.dim_region...';

    INSERT INTO gold.dim_region (region_name, region_group)
    SELECT DISTINCT
        region,
        CASE
            WHEN region IN ('North', 'South', 'East', 'West') THEN 'Americas'
            WHEN region IN ('EMEA', 'Europe')                 THEN 'EMEA'
            ELSE 'Other'
        END
    FROM silver.sales_orders
    WHERE region IS NOT NULL
    ON CONFLICT (region_name) DO NOTHING;

    RAISE NOTICE 'dim_region loaded.';
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load dim_sales_rep
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_dim_sales_rep()
LANGUAGE plpgsql AS $$
BEGIN
    RAISE NOTICE 'Loading gold.dim_sales_rep...';

    -- Insert placeholder reps from orders if HR table not loaded
    INSERT INTO gold.dim_sales_rep (sales_rep_id, rep_name, region, department)
    SELECT DISTINCT
        o.sales_rep_id,
        COALESCE(r.rep_name, 'Rep ' || o.sales_rep_id)     AS rep_name,
        o.region,
        COALESCE(r.department, 'Sales')                     AS department
    FROM silver.sales_orders o
    LEFT JOIN silver.sales_reps r USING (sales_rep_id)
    WHERE o.sales_rep_id IS NOT NULL
    ON CONFLICT (sales_rep_id) DO NOTHING;

    RAISE NOTICE 'dim_sales_rep loaded.';
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load fact_sales
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_fact_sales()
LANGUAGE plpgsql AS $$
DECLARE
    v_start    TIMESTAMP := CURRENT_TIMESTAMP;
    v_inserted INT;
BEGIN
    RAISE NOTICE 'Loading gold.fact_sales...';

    TRUNCATE TABLE gold.fact_sales;

    INSERT INTO gold.fact_sales (
        order_date_key, ship_date_key,
        customer_key, product_key, rep_key, region_key,
        order_id, order_status,
        quantity, unit_price, discount_pct, discount_amount,
        gross_revenue, net_revenue,
        cost_of_goods, gross_profit, gross_profit_margin,
        days_to_ship
    )
    SELECT
        -- Date keys
        TO_CHAR(o.order_date, 'YYYYMMDD')::INT         AS order_date_key,
        TO_CHAR(o.ship_date,  'YYYYMMDD')::INT         AS ship_date_key,
        -- Dimension lookups
        c.customer_key,
        p.product_key,
        sr.rep_key,
        r.region_key,
        -- Degenerate dims
        o.order_id,
        o.order_status,
        -- Measures
        o.quantity,
        o.unit_price,
        o.discount_pct,
        o.discount_amount,
        o.gross_revenue,
        o.net_revenue,
        -- Cost and profit (from product cost)
        ROUND(p.cost_price * o.quantity, 2)            AS cost_of_goods,
        ROUND(o.net_revenue - (p.cost_price * o.quantity), 2) AS gross_profit,
        CASE WHEN o.net_revenue > 0
             THEN ROUND((o.net_revenue - p.cost_price * o.quantity)
                        / o.net_revenue * 100, 2)
             ELSE 0
        END                                             AS gross_profit_margin,
        o.days_to_ship
    FROM silver.sales_orders o
    LEFT JOIN gold.dim_customer c  ON o.customer_id  = c.customer_id
    LEFT JOIN gold.dim_product  p  ON o.product_id   = p.product_id
    LEFT JOIN gold.dim_sales_rep sr ON o.sales_rep_id = sr.sales_rep_id
    LEFT JOIN gold.dim_region   r  ON o.region        = r.region_name
    WHERE o.order_status != 'Cancelled';    -- exclude cancelled orders from analytics

    GET DIAGNOSTICS v_inserted = ROW_COUNT;
    RAISE NOTICE 'fact_sales: % rows loaded in %ms',
        v_inserted, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
END;
$$;


-- -------------------------------------------------------------
-- MASTER GOLD LOAD PROCEDURE
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE gold.load_all()
LANGUAGE plpgsql AS $$
DECLARE
    v_start TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE 'GOLD LAYER LOAD STARTED: %', v_start;
    RAISE NOTICE '========================================';

    CALL gold.load_dim_date();
    CALL gold.load_dim_customer();
    CALL gold.load_dim_product();
    CALL gold.load_dim_region();
    CALL gold.load_dim_sales_rep();
    CALL gold.load_fact_sales();

    RAISE NOTICE '========================================';
    RAISE NOTICE 'GOLD LAYER COMPLETE — Total time: %ms',
        EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
    RAISE NOTICE '========================================';
END;
$$;
