-- =============================================================
-- BRONZE LAYER — Data Load Procedures
-- Author: Geethasree Manikonda
-- Description: Stored procedures to load raw data into bronze
--              tables. Uses TRUNCATE + INSERT pattern (full load).
--              For incremental loads, switch to INSERT where not exists.
-- =============================================================

-- -------------------------------------------------------------
-- PROCEDURE: Load CRM Customers
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE bronze.load_crm_customers()
LANGUAGE plpgsql AS $$
DECLARE
    v_start_time  TIMESTAMP := CURRENT_TIMESTAMP;
    v_row_count   INT;
BEGIN
    RAISE NOTICE 'Loading bronze.crm_customers — started at %', v_start_time;

    -- Full truncate-reload (replace with incremental for production)
    TRUNCATE TABLE bronze.crm_customers;

    -- Insert from source (replace with actual source connection/COPY command)
    INSERT INTO bronze.crm_customers (
        customer_id, first_name, last_name, email, phone,
        gender, date_of_birth, country, city, signup_date, customer_segment
    )
    -- Sample data representing CRM source
    VALUES
        ('C001', 'Emma',    'Johnson',  'emma.j@email.com',    '555-0101', 'Female', '1990-03-15', 'USA',    'New York',    '2021-01-10', 'Premium'),
        ('C002', 'James',   'Smith',    'james.s@email.com',   '555-0102', 'Male',   '1985-07-22', 'USA',    'Chicago',     '2021-02-14', 'Standard'),
        ('C003', 'Olivia',  'Brown',    'olivia.b@email.com',  '555-0103', 'Female', '1992-11-08', 'UK',     'London',      '2021-03-20', 'Premium'),
        ('C004', 'William', 'Davis',    'william.d@email.com', '555-0104', 'Male',   '1988-05-30', 'Canada', 'Toronto',     '2021-04-05', 'Standard'),
        ('C005', 'Sophia',  'Wilson',   'sophia.w@email.com',  '555-0105', 'Female', '1995-09-12', 'USA',    'Los Angeles', '2021-05-18', 'Premium'),
        ('C006', 'Liam',    'Martinez', 'liam.m@email.com',    '555-0106', 'Male',   '1991-01-25', 'USA',    'Houston',     '2021-06-30', 'Standard'),
        ('C007', 'Ava',     'Anderson', 'ava.a@email.com',     '555-0107', 'Female', '1987-04-17', 'UK',     'Manchester',  '2021-07-11', 'Premium'),
        ('C008', 'Noah',    'Thomas',   'noah.t@email.com',    '555-0108', 'Male',   '1993-08-03', 'USA',    'Phoenix',     '2021-08-22', 'Standard'),
        ('C009', 'Isabella','Jackson',  'isabella.j@email.com','555-0109', 'Female', '1989-12-19', 'Canada', 'Vancouver',   '2021-09-14', 'Premium'),
        ('C010', 'Mason',   'White',    'mason.w@email.com',   '555-0110', 'Male',   '1994-06-28', 'USA',    'San Antonio', '2021-10-05', 'Standard');

    GET DIAGNOSTICS v_row_count = ROW_COUNT;
    RAISE NOTICE 'bronze.crm_customers loaded: % rows in %ms',
        v_row_count, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start_time);
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load ERP Products
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE bronze.load_erp_products()
LANGUAGE plpgsql AS $$
DECLARE
    v_start_time  TIMESTAMP := CURRENT_TIMESTAMP;
    v_row_count   INT;
BEGIN
    RAISE NOTICE 'Loading bronze.erp_products — started at %', v_start_time;
    TRUNCATE TABLE bronze.erp_products;

    INSERT INTO bronze.erp_products (
        product_id, product_name, category, sub_category,
        unit_price, cost_price, stock_quantity, supplier_id,
        warehouse_location, is_active, created_date
    )
    VALUES
        ('P001', 'Laptop Pro 15',       'Electronics', 'Computers',    '$1299.99', '$850.00',  '45',  'S001', 'Warehouse A', 'Y',     '2020-01-15'),
        ('P002', 'Wireless Mouse',      'Electronics', 'Accessories',  '$29.99',   '$12.00',   '320', 'S002', 'Warehouse A', 'Y',     '2020-02-10'),
        ('P003', 'Office Chair',        'Furniture',   'Seating',      '$349.00',  '$180.00',  '78',  'S003', 'Warehouse B', 'Y',     '2020-03-05'),
        ('P004', 'Standing Desk',       'Furniture',   'Desks',        '$599.00',  '$310.00',  '34',  'S003', 'Warehouse B', 'Y',     '2020-04-20'),
        ('P005', 'USB-C Hub',           'Electronics', 'Accessories',  '$49.99',   '$18.00',   '210', 'S002', 'Warehouse A', 'Y',     '2020-05-12'),
        ('P006', 'Monitor 27"',         'Electronics', 'Displays',     '$449.99',  '$270.00',  '62',  'S001', 'Warehouse A', 'Y',     '2020-06-08'),
        ('P007', 'Mechanical Keyboard', 'Electronics', 'Accessories',  '$129.99',  '$65.00',   '155', 'S002', 'Warehouse A', 'Y',     '2020-07-14'),
        ('P008', 'Webcam HD',           'Electronics', 'Accessories',  '$79.99',   '$35.00',   '88',  'S002', 'Warehouse A', 'N',     '2020-08-19'),
        ('P009', 'Desk Lamp LED',       'Furniture',   'Lighting',     '$59.99',   '$22.00',   '176', 'S004', 'Warehouse B', 'Y',     '2020-09-25'),
        ('P010', 'Laptop Stand',        'Electronics', 'Accessories',  '$39.99',   '$14.00',   '290', 'S002', 'Warehouse A', 'Y',     '2020-10-30');

    GET DIAGNOSTICS v_row_count = ROW_COUNT;
    RAISE NOTICE 'bronze.erp_products loaded: % rows in %ms',
        v_row_count, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start_time);
END;
$$;


-- -------------------------------------------------------------
-- PROCEDURE: Load ERP Sales Orders
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE bronze.load_erp_sales_orders()
LANGUAGE plpgsql AS $$
DECLARE
    v_start_time  TIMESTAMP := CURRENT_TIMESTAMP;
    v_row_count   INT;
BEGIN
    RAISE NOTICE 'Loading bronze.erp_sales_orders — started at %', v_start_time;
    TRUNCATE TABLE bronze.erp_sales_orders;

    INSERT INTO bronze.erp_sales_orders (
        order_id, customer_id, product_id, order_date, ship_date,
        quantity, unit_price, discount, sales_rep_id, region, order_status
    )
    VALUES
        ('O001', 'C001', 'P001', '2023-01-05', '2023-01-08', '1',  '$1299.99', '10%', 'R001', 'North',  'Completed'),
        ('O002', 'C002', 'P002', '2023-01-12', '2023-01-14', '2',  '$29.99',   '0%',  'R002', 'South',  'Completed'),
        ('O003', 'C003', 'P006', '2023-01-20', '2023-01-24', '1',  '$449.99',  '5%',  'R001', 'East',   'Completed'),
        ('O004', 'C004', 'P003', '2023-02-03', '2023-02-07', '2',  '$349.00',  '0%',  'R003', 'West',   'Completed'),
        ('O005', 'C005', 'P007', '2023-02-14', '2023-02-16', '1',  '$129.99',  '15%', 'R002', 'North',  'Completed'),
        ('O006', 'C001', 'P005', '2023-02-28', '2023-03-02', '3',  '$49.99',   '0%',  'R001', 'North',  'Completed'),
        ('O007', 'C006', 'P004', '2023-03-10', '2023-03-15', '1',  '$599.00',  '10%', 'R004', 'South',  'Completed'),
        ('O008', 'C007', 'P001', '2023-03-22', '2023-03-25', '2',  '$1299.99', '5%',  'R001', 'East',   'Completed'),
        ('O009', 'C008', 'P009', '2023-04-05', '2023-04-07', '1',  '$59.99',   '0%',  'R003', 'West',   'Completed'),
        ('O010', 'C009', 'P010', '2023-04-18', '2023-04-20', '4',  '$39.99',   '0%',  'R002', 'North',  'Completed'),
        ('O011', 'C010', 'P002', '2023-05-02', '2023-05-04', '5',  '$29.99',   '5%',  'R004', 'South',  'Completed'),
        ('O012', 'C003', 'P007', '2023-05-15', '2023-05-18', '1',  '$129.99',  '0%',  'R001', 'East',   'Completed'),
        ('O013', 'C005', 'P006', '2023-06-01', '2023-06-05', '1',  '$449.99',  '10%', 'R002', 'North',  'Completed'),
        ('O014', 'C002', 'P003', '2023-06-20', '2023-06-24', '1',  '$349.00',  '0%',  'R003', 'West',   'Cancelled'),
        ('O015', 'C004', 'P001', '2023-07-08', '2023-07-12', '1',  '$1299.99', '15%', 'R004', 'South',  'Completed');

    GET DIAGNOSTICS v_row_count = ROW_COUNT;
    RAISE NOTICE 'bronze.erp_sales_orders loaded: % rows in %ms',
        v_row_count, EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start_time);
END;
$$;


-- -------------------------------------------------------------
-- MASTER LOAD PROCEDURE — runs all bronze loads in sequence
-- -------------------------------------------------------------
CREATE OR REPLACE PROCEDURE bronze.load_all()
LANGUAGE plpgsql AS $$
DECLARE
    v_start TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE 'BRONZE LAYER FULL LOAD STARTED: %', v_start;
    RAISE NOTICE '========================================';

    CALL bronze.load_crm_customers();
    CALL bronze.load_erp_products();
    CALL bronze.load_erp_sales_orders();

    RAISE NOTICE '========================================';
    RAISE NOTICE 'BRONZE LAYER COMPLETE — Total time: %ms',
        EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_start);
    RAISE NOTICE '========================================';
END;
$$;
