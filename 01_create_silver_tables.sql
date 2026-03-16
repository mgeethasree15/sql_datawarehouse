-- =============================================================
-- SILVER LAYER — Cleaned & Standardised Data
-- Author: Geethasree Manikonda
-- Description: Applies data quality rules, type casting,
--              deduplication, standardisation, and validation.
--              Data is clean, typed, and ready for joining.
-- =============================================================

CREATE SCHEMA IF NOT EXISTS silver;

-- -------------------------------------------------------------
-- SILVER: Customers (cleaned from bronze.crm_customers)
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS silver.customers (
    customer_key        SERIAL          PRIMARY KEY,
    customer_id         VARCHAR(50)     NOT NULL UNIQUE,
    first_name          VARCHAR(100)    NOT NULL,
    last_name           VARCHAR(100)    NOT NULL,
    full_name           VARCHAR(200),
    email               VARCHAR(200),
    phone               VARCHAR(50),
    gender              VARCHAR(10),
    date_of_birth       DATE,
    age                 INT,
    age_group           VARCHAR(20),
    country             VARCHAR(100),
    city                VARCHAR(100),
    signup_date         DATE,
    customer_segment    VARCHAR(50),
    -- Audit columns
    source_system       VARCHAR(20),
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP,
    dw_updated_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP,
    is_valid            BOOLEAN     DEFAULT TRUE
);

-- -------------------------------------------------------------
-- SILVER: Products (cleaned from bronze.erp_products)
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS silver.products (
    product_key         SERIAL          PRIMARY KEY,
    product_id          VARCHAR(50)     NOT NULL UNIQUE,
    product_name        VARCHAR(200)    NOT NULL,
    category            VARCHAR(100),
    sub_category        VARCHAR(100),
    unit_price          NUMERIC(12, 2),
    cost_price          NUMERIC(12, 2),
    gross_margin_pct    NUMERIC(6, 2),
    stock_quantity      INT,
    supplier_id         VARCHAR(50),
    warehouse_location  VARCHAR(100),
    is_active           BOOLEAN,
    created_date        DATE,
    -- Audit columns
    source_system       VARCHAR(20),
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP,
    dw_updated_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- SILVER: Sales Orders (cleaned from bronze.erp_sales_orders)
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS silver.sales_orders (
    order_key           SERIAL          PRIMARY KEY,
    order_id            VARCHAR(50)     NOT NULL UNIQUE,
    customer_id         VARCHAR(50),
    product_id          VARCHAR(50),
    order_date          DATE,
    ship_date           DATE,
    days_to_ship        INT,
    quantity            INT,
    unit_price          NUMERIC(12, 2),
    discount_pct        NUMERIC(5, 2),
    discount_amount     NUMERIC(12, 2),
    gross_revenue       NUMERIC(12, 2),
    net_revenue         NUMERIC(12, 2),
    sales_rep_id        VARCHAR(50),
    region              VARCHAR(100),
    order_status        VARCHAR(50),
    -- Audit columns
    source_system       VARCHAR(20),
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP,
    dw_updated_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- SILVER: Sales Reps
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS silver.sales_reps (
    rep_key             SERIAL          PRIMARY KEY,
    sales_rep_id        VARCHAR(50)     NOT NULL UNIQUE,
    rep_name            VARCHAR(200),
    email               VARCHAR(200),
    region              VARCHAR(100),
    hire_date           DATE,
    department          VARCHAR(100),
    manager_id          VARCHAR(50),
    source_system       VARCHAR(20),
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON SCHEMA silver IS 'Cleaned and standardised layer. Data is typed, deduplicated, validated, and enriched with derived fields.';
