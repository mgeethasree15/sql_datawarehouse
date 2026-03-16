# SQL Data Warehouse — Medallion Architecture

**Tech Stack:** PostgreSQL · SQL · ETL · Star Schema · Data Modelling

## Overview
End-to-end data warehouse built using the **Medallion Architecture** (Bronze → Silver → Gold). Ingests raw data from CRM, ERP, and Web sources, applies incremental cleaning and transformation, and delivers a business-ready star schema optimised for analytics and BI reporting.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    DATA SOURCES                             │
│   CRM (Customers)  ·  ERP (Products, Orders)  ·  HR (Reps) │
└────────────────────────┬────────────────────────────────────┘
                         │ Raw Extract
                         ▼
┌─────────────────────────────────────────────────────────────┐
│  🥉 BRONZE LAYER — Raw Ingestion                            │
│  • Data loaded AS-IS from source systems                    │
│  • All columns stored as VARCHAR (no type enforcement)      │
│  • Full truncate-reload with ingestion timestamp            │
│  Tables: crm_customers, erp_products, erp_sales_orders      │
└────────────────────────┬────────────────────────────────────┘
                         │ Clean & Standardise
                         ▼
┌─────────────────────────────────────────────────────────────┐
│  🥈 SILVER LAYER — Cleaned & Standardised                   │
│  • Type casting, null handling, deduplication               │
│  • Standardised values (gender, boolean, dates)             │
│  • Derived fields (age, days_to_ship, net_revenue)          │
│  • Data quality flags (is_valid)                            │
│  Tables: customers, products, sales_orders, sales_reps      │
└────────────────────────┬────────────────────────────────────┘
                         │ Model & Aggregate
                         ▼
┌─────────────────────────────────────────────────────────────┐
│  🥇 GOLD LAYER — Star Schema (Business-Ready)               │
│  • Dimensional model optimised for analytics                │
│  • Dimensions: date, customer, product, region, sales_rep   │
│  • Fact: fact_sales with full FK relationships              │
│  • Pre-built analytics views for common reporting needs     │
│  • Ready for Power BI / Tableau / direct SQL queries        │
└─────────────────────────────────────────────────────────────┘
```

## Project Structure
```
sql_datawarehouse/
│
├── bronze/
│   ├── 01_create_bronze_tables.sql   # Raw staging tables
│   └── 02_load_bronze.sql            # Load procedures (CRM, ERP, HR)
│
├── silver/
│   ├── 01_create_silver_tables.sql   # Cleaned, typed tables
│   └── 02_transform_silver.sql       # Transformation procedures
│
├── gold/
│   ├── 01_create_gold_tables.sql     # Star schema (dims + fact)
│   ├── 02_load_gold.sql              # Dimension & fact load procedures
│   └── 03_analytics_views.sql        # Pre-built analytics views
│
├── scripts/
│   ├── run_pipeline.sql              # Master ETL runner (Bronze→Silver→Gold)
│   └── data_quality_checks.sql       # Data validation queries
│
└── README.md
```

## Gold Layer — Star Schema
```
                    dim_date
                       │
dim_sales_rep ─── fact_sales ─── dim_customer
                       │
dim_region ────────────┘
                       │
                  dim_product
```

## Analytics Views (Gold Layer)
| View | Description |
|------|-------------|
| `v_monthly_revenue` | Revenue, profit, AOV by month and quarter |
| `v_product_performance` | Sales, margin, discount by product and category |
| `v_customer_analytics` | LTV, RFM scores, order frequency per customer |
| `v_regional_performance` | Revenue and shipping KPIs by region |
| `v_sales_rep_performance` | Rep leaderboard with revenue rank |

## How to Run

```sql
-- Step 1: Create all schemas and tables
\i bronze/01_create_bronze_tables.sql
\i silver/01_create_silver_tables.sql
\i gold/01_create_gold_tables.sql

-- Step 2: Create all procedures
\i bronze/02_load_bronze.sql
\i silver/02_transform_silver.sql
\i gold/02_load_gold.sql
\i gold/03_analytics_views.sql

-- Step 3: Run full pipeline
\i scripts/run_pipeline.sql

-- Step 4: Validate data quality
\i scripts/data_quality_checks.sql
```

## Key Design Decisions
- **Medallion Architecture** — clear separation of raw, clean, and business layers
- **Stored Procedures** — modular, reusable ETL logic with logging and error handling
- **TRUNCATE + INSERT** — simple full-load pattern; swap for incremental with `ON CONFLICT`
- **SCD Type 1** — dimensions use upsert (`ON CONFLICT DO UPDATE`) for simplicity
- **Data Quality Flags** — `is_valid` column in silver lets bad records flow through without blocking the pipeline
- **Derived Metrics in Gold** — `gross_profit`, `days_to_ship`, `price_tier`, `age_group`, `tenure_months` all computed once at load time
