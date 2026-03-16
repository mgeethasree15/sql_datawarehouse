-- =============================================================
-- BRONZE LAYER — Raw Data Ingestion
-- Author: Geethasree Manikonda
-- Description: Creates raw staging tables that mirror source
--              systems exactly. No transformations applied.
--              Data is loaded as-is from CRM, ERP, and Web.
-- =============================================================

CREATE SCHEMA IF NOT EXISTS bronze;

-- -------------------------------------------------------------
-- SOURCE 1: CRM — Customer Data
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bronze.crm_customers (
    customer_id         VARCHAR(50),
    first_name          VARCHAR(100),
    last_name           VARCHAR(100),
    email               VARCHAR(200),
    phone               VARCHAR(50),
    gender              VARCHAR(20),
    date_of_birth       VARCHAR(50),     -- raw string, not validated
    country             VARCHAR(100),
    city                VARCHAR(100),
    signup_date         VARCHAR(50),     -- raw string
    customer_segment    VARCHAR(50),
    raw_source          VARCHAR(20)  DEFAULT 'CRM',
    ingestion_timestamp TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- SOURCE 2: ERP — Product & Inventory Data
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bronze.erp_products (
    product_id          VARCHAR(50),
    product_name        VARCHAR(200),
    category            VARCHAR(100),
    sub_category        VARCHAR(100),
    unit_price          VARCHAR(50),     -- raw, may contain symbols
    cost_price          VARCHAR(50),
    stock_quantity      VARCHAR(50),
    supplier_id         VARCHAR(50),
    warehouse_location  VARCHAR(100),
    is_active           VARCHAR(10),     -- raw 'Y'/'N'/'true'/'false'
    created_date        VARCHAR(50),
    raw_source          VARCHAR(20)  DEFAULT 'ERP',
    ingestion_timestamp TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- SOURCE 3: ERP — Sales Orders
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bronze.erp_sales_orders (
    order_id            VARCHAR(50),
    customer_id         VARCHAR(50),
    product_id          VARCHAR(50),
    order_date          VARCHAR(50),
    ship_date           VARCHAR(50),
    quantity            VARCHAR(50),
    unit_price          VARCHAR(50),
    discount            VARCHAR(50),     -- raw %, may be '10%' or '0.10'
    sales_rep_id        VARCHAR(50),
    region              VARCHAR(100),
    order_status        VARCHAR(50),
    raw_source          VARCHAR(20)  DEFAULT 'ERP',
    ingestion_timestamp TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- SOURCE 4: Web Analytics — Website Events
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bronze.web_events (
    event_id            VARCHAR(100),
    customer_id         VARCHAR(50),
    session_id          VARCHAR(100),
    event_type          VARCHAR(50),
    page_url            VARCHAR(500),
    event_timestamp     VARCHAR(50),
    device_type         VARCHAR(50),
    browser             VARCHAR(50),
    country             VARCHAR(100),
    raw_source          VARCHAR(20)  DEFAULT 'WEB',
    ingestion_timestamp TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------------
-- SOURCE 5: HR — Sales Representatives
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bronze.hr_sales_reps (
    sales_rep_id        VARCHAR(50),
    rep_name            VARCHAR(200),
    email               VARCHAR(200),
    region              VARCHAR(100),
    hire_date           VARCHAR(50),
    department          VARCHAR(100),
    manager_id          VARCHAR(50),
    raw_source          VARCHAR(20)  DEFAULT 'HR',
    ingestion_timestamp TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON SCHEMA bronze IS 'Raw ingestion layer — data loaded as-is from source systems. No business logic applied.';
