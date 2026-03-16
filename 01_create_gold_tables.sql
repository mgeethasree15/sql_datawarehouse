-- =============================================================
-- GOLD LAYER — Star Schema (Dimensions + Facts)
-- Author: Geethasree Manikonda
-- Description: Business-ready dimensional model. Optimised for
--              analytics, reporting, and Power BI consumption.
--              Implements a star schema with SCD Type 1 dims.
-- =============================================================

CREATE SCHEMA IF NOT EXISTS gold;

-- =============================================================
-- DIMENSION TABLES
-- =============================================================

-- -------------------------------------------------------------
-- DIM: Date (pre-built calendar dimension)
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gold.dim_date (
    date_key            INT             PRIMARY KEY,     -- YYYYMMDD format
    full_date           DATE            NOT NULL UNIQUE,
    day_of_week         INT,
    day_name            VARCHAR(10),
    day_of_month        INT,
    day_of_year         INT,
    week_of_year        INT,
    month_number        INT,
    month_name          VARCHAR(10),
    month_short         VARCHAR(3),
    quarter             INT,
    quarter_name        VARCHAR(6),
    year                INT,
    is_weekend          BOOLEAN,
    is_month_end        BOOLEAN,
    is_quarter_end      BOOLEAN,
    is_year_end         BOOLEAN
);

-- -------------------------------------------------------------
-- DIM: Customer
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gold.dim_customer (
    customer_key        INT             PRIMARY KEY,
    customer_id         VARCHAR(50)     NOT NULL UNIQUE,
    full_name           VARCHAR(200),
    email               VARCHAR(200),
    gender              VARCHAR(10),
    age                 INT,
    age_group           VARCHAR(20),
    country             VARCHAR(100),
    city                VARCHAR(100),
    customer_segment    VARCHAR(50),
    signup_date         DATE,
    signup_year         INT,
    signup_month        INT,
    tenure_months       INT,            -- months since signup
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP,
    dw_updated_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- DIM: Product
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gold.dim_product (
    product_key         INT             PRIMARY KEY,
    product_id          VARCHAR(50)     NOT NULL UNIQUE,
    product_name        VARCHAR(200),
    category            VARCHAR(100),
    sub_category        VARCHAR(100),
    unit_price          NUMERIC(12, 2),
    cost_price          NUMERIC(12, 2),
    gross_margin_pct    NUMERIC(6, 2),
    price_tier          VARCHAR(20),    -- Budget / Mid / Premium
    is_active           BOOLEAN,
    warehouse_location  VARCHAR(100),
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- DIM: Region
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gold.dim_region (
    region_key          SERIAL          PRIMARY KEY,
    region_name         VARCHAR(100)    NOT NULL UNIQUE,
    region_group        VARCHAR(50)     -- e.g. Americas / EMEA / APAC
);

-- -------------------------------------------------------------
-- DIM: Sales Rep
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gold.dim_sales_rep (
    rep_key             INT             PRIMARY KEY,
    sales_rep_id        VARCHAR(50)     NOT NULL UNIQUE,
    rep_name            VARCHAR(200),
    region              VARCHAR(100),
    department          VARCHAR(100),
    hire_date           DATE,
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================
-- FACT TABLES
-- =============================================================

-- -------------------------------------------------------------
-- FACT: Sales (grain = one row per order line)
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gold.fact_sales (
    sales_key           BIGSERIAL       PRIMARY KEY,
    -- Dimension foreign keys
    order_date_key      INT             REFERENCES gold.dim_date(date_key),
    ship_date_key       INT             REFERENCES gold.dim_date(date_key),
    customer_key        INT             REFERENCES gold.dim_customer(customer_key),
    product_key         INT             REFERENCES gold.dim_product(product_key),
    rep_key             INT             REFERENCES gold.dim_sales_rep(rep_key),
    region_key          INT             REFERENCES gold.dim_region(region_key),
    -- Degenerate dimensions
    order_id            VARCHAR(50),
    order_status        VARCHAR(50),
    -- Measures
    quantity            INT,
    unit_price          NUMERIC(12, 2),
    discount_pct        NUMERIC(5, 2),
    discount_amount     NUMERIC(12, 2),
    gross_revenue       NUMERIC(12, 2),
    net_revenue         NUMERIC(12, 2),
    cost_of_goods       NUMERIC(12, 2),
    gross_profit        NUMERIC(12, 2),
    gross_profit_margin NUMERIC(6, 2),
    days_to_ship        INT,
    -- Audit
    dw_created_at       TIMESTAMP   DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for common filter patterns
CREATE INDEX IF NOT EXISTS idx_fact_sales_order_date   ON gold.fact_sales(order_date_key);
CREATE INDEX IF NOT EXISTS idx_fact_sales_customer     ON gold.fact_sales(customer_key);
CREATE INDEX IF NOT EXISTS idx_fact_sales_product      ON gold.fact_sales(product_key);
CREATE INDEX IF NOT EXISTS idx_fact_sales_region       ON gold.fact_sales(region_key);

COMMENT ON SCHEMA gold IS 'Business-ready star schema. Optimised for analytics and BI consumption. Source of truth for all reporting.';
