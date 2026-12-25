-- ============================================================
-- NZ Retail Sales & Inventory Forecasting - SQL Analysis
-- Dialect: PostgreSQL (simulated NZ retail data, 2023-2025)
-- Tables: dim_date, dim_product, dim_store, dim_supplier,
--         fact_sales, fact_inventory
-- ============================================================

-- ------------------------------------------------------------
-- 1. CREATE DATABASE
-- ------------------------------------------------------------
CREATE DATABASE nz_retail_project;


-- ------------------------------------------------------------
-- 2. CREATE TABLES
-- ------------------------------------------------------------
DROP TABLE IF EXISTS fact_inventory;
DROP TABLE IF EXISTS fact_sales;
DROP TABLE IF EXISTS dim_product;
DROP TABLE IF EXISTS dim_supplier;
DROP TABLE IF EXISTS dim_store;
DROP TABLE IF EXISTS dim_date;

CREATE TABLE dim_date
(
    date            DATE PRIMARY KEY,
    year            INT,
    quarter         VARCHAR(2),
    month_number    INT,
    month_name      VARCHAR(10),
    iso_year        INT,
    week_number     INT,
    week_start_date DATE,
    day_name        VARCHAR(10),
    is_weekend      INT,
    season          VARCHAR(10)
);

CREATE TABLE dim_store
(
    store_id   VARCHAR(10) PRIMARY KEY,
    store_name VARCHAR(50),
    region     VARCHAR(30),
    city       VARCHAR(30),
    country    VARCHAR(30)
);

CREATE TABLE dim_supplier
(
    supplier_id             VARCHAR(10) PRIMARY KEY,
    supplier_name           VARCHAR(50),
    supplier_region         VARCHAR(30),
    standard_lead_time_days INT
);

CREATE TABLE dim_product
(
    product_id              VARCHAR(10) PRIMARY KEY,
    product_name            VARCHAR(80),
    category                VARCHAR(30),
    subcategory             VARCHAR(30),
    brand                   VARCHAR(30),
    unit_cost_nzd           NUMERIC(10,2),
    list_price_nzd          NUMERIC(10,2),
    supplier_id             VARCHAR(10) REFERENCES dim_supplier(supplier_id),
    reorder_level           INT,
    supplier_lead_time_days INT
);

CREATE TABLE fact_sales
(
    transaction_id    INT PRIMARY KEY,
    transaction_date  DATE REFERENCES dim_date(date),
    product_id        VARCHAR(10) REFERENCES dim_product(product_id),
    store_id          VARCHAR(10) REFERENCES dim_store(store_id),
    customer_id       VARCHAR(10),
    quantity          INT,
    unit_price_nzd    NUMERIC(10,2),   -- price after discount
    discount_pct      NUMERIC(5,2),
    sales_revenue_nzd NUMERIC(12,2),
    unit_cost_nzd     NUMERIC(10,2),
    cost_of_goods_nzd NUMERIC(12,2),
    gross_profit_nzd  NUMERIC(12,2),
    promotion_flag    INT,
    payment_method    VARCHAR(20),
    price_match_flag  INT
);

CREATE TABLE fact_inventory
(
    snapshot_date           DATE REFERENCES dim_date(date),
    product_id              VARCHAR(10) REFERENCES dim_product(product_id),
    store_id                VARCHAR(10) REFERENCES dim_store(store_id),
    opening_stock_units     INT,
    stock_received_units    INT,
    units_sold_proxy        INT,
    closing_stock_units     INT,
    supplier_lead_time_days INT,
    safety_stock_units      INT,
    stockout_flag           INT,
    emergency_units         INT,
    days_in_week            INT,
    data_type               VARCHAR(15),
    PRIMARY KEY (snapshot_date, product_id, store_id)
);


-- ------------------------------------------------------------
-- 3. LOAD DATA (run in psql, change the folder path)
-- ------------------------------------------------------------
-- \copy dim_date      FROM 'data/Dim_Date.csv'      CSV HEADER
-- \copy dim_store     FROM 'data/Dim_Store.csv'     CSV HEADER
-- \copy dim_supplier  FROM 'data/Dim_Supplier.csv'  CSV HEADER
-- \copy dim_product   FROM 'data/Dim_Product.csv'   CSV HEADER
-- \copy fact_sales    FROM 'data/Fact_Sales.csv'    CSV HEADER
-- \copy fact_inventory FROM 'data/Fact_Inventory_Weekly_SIMULATED.csv' CSV HEADER


-- ------------------------------------------------------------
-- 4. DATA CHECKS
-- ------------------------------------------------------------
SELECT * FROM fact_sales LIMIT 10;

-- Row counts
SELECT 'fact_sales' AS table_name, COUNT(*) AS total_rows FROM fact_sales
UNION ALL
SELECT 'fact_inventory', COUNT(*) FROM fact_inventory;

-- Date range
SELECT MIN(transaction_date) AS first_sale, MAX(transaction_date) AS last_sale
FROM fact_sales;


-- ------------------------------------------------------------
-- 5. DATA CLEANING
-- ------------------------------------------------------------
-- Rows with missing key values
SELECT *
FROM fact_sales
WHERE transaction_id IS NULL
   OR transaction_date IS NULL
   OR product_id IS NULL
   OR store_id IS NULL
   OR quantity IS NULL
   OR sales_revenue_nzd IS NULL
   OR cost_of_goods_nzd IS NULL;

-- Remove them (none expected in this dataset)
DELETE FROM fact_sales
WHERE transaction_id IS NULL
   OR transaction_date IS NULL
   OR product_id IS NULL
   OR store_id IS NULL
   OR quantity IS NULL
   OR sales_revenue_nzd IS NULL
   OR cost_of_goods_nzd IS NULL;

-- Duplicate transaction IDs (should return 0 rows)
SELECT transaction_id, COUNT(*)
FROM fact_sales
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- Sanity check: gross profit must equal revenue minus cost (should return 0 rows)
SELECT *
FROM fact_sales
WHERE ABS(gross_profit_nzd - (sales_revenue_nzd - cost_of_goods_nzd)) > 0.05;


-- ------------------------------------------------------------
-- 6. DATA EXPLORATION
-- ------------------------------------------------------------
-- How many sales do we have?
SELECT COUNT(*) AS total_sales FROM fact_sales;

-- How many unique customers do we have?
SELECT COUNT(DISTINCT customer_id) AS unique_customers FROM fact_sales;

-- Categories, regions and years in the data
SELECT DISTINCT category FROM dim_product ORDER BY 1;
SELECT DISTINCT region   FROM dim_store   ORDER BY 1;
SELECT DISTINCT year     FROM dim_date    ORDER BY 1;


-- ------------------------------------------------------------
-- 7. DATA ANALYSIS: BUSINESS QUESTIONS
-- ------------------------------------------------------------
-- Sales
-- Q.1  Retrieve all sales made on 2025-12-24.
-- Q.2  Retrieve all Electronics transactions in Nov-2025 where quantity is 3 or more.
-- Q.3  Total revenue, gross profit and margin % for each year.
-- Q.4  Total revenue and gross profit by category.
-- Q.5  Revenue by region with its share of total revenue.
-- Q.6  Top 10 products by gross profit.
-- Q.7  Average order value for each month. Find the best month in each year.
-- Q.8  Top 5 customers by total revenue.
-- Q.9  Number of unique customers in each category.
-- Q.10 Year-over-year revenue growth by category.
-- Q.11 Promotion vs non-promotion revenue and margin by year.
-- Q.12 Revenue by season and weekday vs weekend.
-- Q.13 Price-match transactions: how often and what margin?
-- Q.14 Revenue by payment method.
--
-- Forecast support
-- Q.15 Monthly revenue and seasonal index (month vs yearly average).
--
-- Inventory
-- Q.16 Stock on hand and stock value at the last snapshot, by category.
-- Q.17 Days of cover by product and store (last snapshot, 13-week demand).
-- Q.18 Items at or below safety stock, ranked by days of cover.
-- Q.19 Stock-out rate by region and year.
-- Q.20 Overstocked items (more than 120 days of cover) and their value.


-- Q.1 Retrieve all sales made on 2025-12-24
SELECT *
FROM fact_sales
WHERE transaction_date = '2025-12-24';


-- Q.2 Electronics transactions in Nov-2025 where quantity is 3 or more
SELECT s.*
FROM fact_sales s
JOIN dim_product p ON p.product_id = s.product_id
WHERE p.category = 'Electronics'
  AND TO_CHAR(s.transaction_date, 'YYYY-MM') = '2025-11'
  AND s.quantity >= 3;


-- Q.3 Revenue, gross profit and margin % for each year
SELECT
    d.year,
    ROUND(SUM(s.sales_revenue_nzd), 0)                                  AS revenue,
    ROUND(SUM(s.gross_profit_nzd), 0)                                   AS gross_profit,
    ROUND(100.0 * SUM(s.gross_profit_nzd) / SUM(s.sales_revenue_nzd), 1) AS gross_margin_pct,
    SUM(s.quantity)                                                     AS units_sold
FROM fact_sales s
JOIN dim_date d ON d.date = s.transaction_date
GROUP BY d.year
ORDER BY d.year;


-- Q.4 Revenue and gross profit by category
SELECT
    p.category,
    ROUND(SUM(s.sales_revenue_nzd), 0) AS revenue,
    ROUND(SUM(s.gross_profit_nzd), 0)  AS gross_profit,
    COUNT(*)                           AS total_orders
FROM fact_sales s
JOIN dim_product p ON p.product_id = s.product_id
GROUP BY p.category
ORDER BY revenue DESC;


-- Q.5 Revenue by region with share of total
SELECT
    st.region,
    ROUND(SUM(s.sales_revenue_nzd), 0) AS revenue,
    ROUND(100.0 * SUM(s.sales_revenue_nzd)
          / SUM(SUM(s.sales_revenue_nzd)) OVER (), 1) AS revenue_share_pct
FROM fact_sales s
JOIN dim_store st ON st.store_id = s.store_id
GROUP BY st.region
ORDER BY revenue DESC;


-- Q.6 Top 10 products by gross profit
SELECT
    p.product_name,
    p.category,
    SUM(s.quantity)                                                      AS units_sold,
    ROUND(SUM(s.gross_profit_nzd), 0)                                    AS gross_profit,
    ROUND(100.0 * SUM(s.gross_profit_nzd) / SUM(s.sales_revenue_nzd), 1) AS gross_margin_pct
FROM fact_sales s
JOIN dim_product p ON p.product_id = s.product_id
GROUP BY p.product_name, p.category
ORDER BY gross_profit DESC
LIMIT 10;


-- Q.7 Average order value for each month, and the best month in each year
SELECT year, month, avg_order_value
FROM
(
    SELECT
        d.year,
        d.month_number AS month,
        ROUND(AVG(s.sales_revenue_nzd), 2) AS avg_order_value,
        RANK() OVER (PARTITION BY d.year ORDER BY AVG(s.sales_revenue_nzd) DESC) AS rnk
    FROM fact_sales s
    JOIN dim_date d ON d.date = s.transaction_date
    GROUP BY d.year, d.month_number
) AS t1
WHERE rnk = 1
ORDER BY year;


-- Q.8 Top 5 customers by total revenue
SELECT
    customer_id,
    ROUND(SUM(sales_revenue_nzd), 0) AS total_revenue,
    COUNT(*)                         AS total_orders
FROM fact_sales
GROUP BY customer_id
ORDER BY total_revenue DESC
LIMIT 5;


-- Q.9 Unique customers in each category
SELECT
    p.category,
    COUNT(DISTINCT s.customer_id) AS unique_customers
FROM fact_sales s
JOIN dim_product p ON p.product_id = s.product_id
GROUP BY p.category
ORDER BY unique_customers DESC;


-- Q.10 Year-over-year revenue growth by category
WITH yearly AS
(
    SELECT
        p.category,
        d.year,
        SUM(s.sales_revenue_nzd) AS revenue
    FROM fact_sales s
    JOIN dim_product p ON p.product_id = s.product_id
    JOIN dim_date d    ON d.date = s.transaction_date
    GROUP BY p.category, d.year
)
SELECT
    category,
    year,
    ROUND(revenue, 0) AS revenue,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (PARTITION BY category ORDER BY year))
          / LAG(revenue) OVER (PARTITION BY category ORDER BY year), 1) AS yoy_growth_pct
FROM yearly
ORDER BY category, year;


-- Q.11 Promotion vs non-promotion revenue and margin by year
SELECT
    d.year,
    CASE WHEN s.promotion_flag = 1 THEN 'Promotion' ELSE 'Regular' END AS sale_type,
    ROUND(SUM(s.sales_revenue_nzd), 0)                                    AS revenue,
    ROUND(100.0 * SUM(s.sales_revenue_nzd)
          / SUM(SUM(s.sales_revenue_nzd)) OVER (PARTITION BY d.year), 1)  AS revenue_share_pct,
    ROUND(100.0 * SUM(s.gross_profit_nzd) / SUM(s.sales_revenue_nzd), 1)  AS gross_margin_pct
FROM fact_sales s
JOIN dim_date d ON d.date = s.transaction_date
GROUP BY d.year, s.promotion_flag
ORDER BY d.year, sale_type;


-- Q.12 Revenue by season and weekday vs weekend
SELECT
    d.season,
    CASE WHEN d.is_weekend = 1 THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    ROUND(SUM(s.sales_revenue_nzd), 0) AS revenue,
    COUNT(*)                           AS total_orders
FROM fact_sales s
JOIN dim_date d ON d.date = s.transaction_date
GROUP BY d.season, d.is_weekend
ORDER BY d.season, day_type;


-- Q.13 Price-match transactions: how often and what margin?
SELECT
    CASE WHEN price_match_flag = 1 THEN 'Price matched' ELSE 'Normal price' END AS price_type,
    COUNT(*)                                                                  AS total_orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)                        AS share_of_orders_pct,
    ROUND(100.0 * SUM(gross_profit_nzd) / SUM(sales_revenue_nzd), 1)          AS gross_margin_pct
FROM fact_sales
GROUP BY price_match_flag;


-- Q.14 Revenue by payment method
SELECT
    payment_method,
    ROUND(SUM(sales_revenue_nzd), 0) AS revenue,
    COUNT(*)                         AS total_orders
FROM fact_sales
GROUP BY payment_method
ORDER BY revenue DESC;


-- Q.15 Monthly revenue and seasonal index (month average vs overall average month)
WITH monthly AS
(
    SELECT
        d.year,
        d.month_number,
        SUM(s.sales_revenue_nzd) AS revenue
    FROM fact_sales s
    JOIN dim_date d ON d.date = s.transaction_date
    GROUP BY d.year, d.month_number
),
indexed AS
(
    SELECT
        year,
        month_number,
        revenue,
        revenue / AVG(revenue) OVER (PARTITION BY year) AS month_vs_year_avg
    FROM monthly
)
SELECT
    month_number,
    ROUND(AVG(month_vs_year_avg)::NUMERIC, 2) AS seasonal_index
FROM indexed
GROUP BY month_number
ORDER BY month_number;


-- Q.16 Stock on hand and stock value at the last snapshot, by category
WITH last_snapshot AS
(
    SELECT MAX(snapshot_date) AS snap_date FROM fact_inventory
)
SELECT
    p.category,
    SUM(i.closing_stock_units)                              AS stock_on_hand,
    ROUND(SUM(i.closing_stock_units * p.unit_cost_nzd), 0)  AS stock_value_cost
FROM fact_inventory i
JOIN dim_product p ON p.product_id = i.product_id
JOIN last_snapshot l ON l.snap_date = i.snapshot_date
GROUP BY p.category
ORDER BY stock_value_cost DESC;


-- Q.17 Days of cover by product and store (last snapshot vs last 13 weeks of demand)
WITH last_snapshot AS
(
    SELECT MAX(snapshot_date) AS snap_date FROM fact_inventory
),
demand AS
(
    SELECT
        product_id,
        store_id,
        SUM(units_sold_proxy) / 91.0 AS daily_demand      -- 13 weeks = 91 days
    FROM fact_inventory
    WHERE snapshot_date > (SELECT snap_date FROM last_snapshot) - INTERVAL '91 days'
    GROUP BY product_id, store_id
)
SELECT
    i.product_id,
    i.store_id,
    i.closing_stock_units,
    ROUND(d.daily_demand::NUMERIC, 2) AS daily_demand,
    CASE
        WHEN d.daily_demand > 0
        THEN ROUND((i.closing_stock_units / d.daily_demand)::NUMERIC, 1)
    END AS days_of_cover
FROM fact_inventory i
JOIN last_snapshot l ON l.snap_date = i.snapshot_date
LEFT JOIN demand d   ON d.product_id = i.product_id AND d.store_id = i.store_id
ORDER BY days_of_cover NULLS LAST
LIMIT 50;


-- Q.18 Items at or below safety stock at the last snapshot
WITH last_snapshot AS
(
    SELECT MAX(snapshot_date) AS snap_date FROM fact_inventory
)
SELECT
    p.product_name,
    st.store_name,
    i.closing_stock_units,
    i.safety_stock_units,
    CASE WHEN i.closing_stock_units = 0 THEN 'Out of stock' ELSE 'Critical' END AS status
FROM fact_inventory i
JOIN last_snapshot l ON l.snap_date = i.snapshot_date
JOIN dim_product p   ON p.product_id = i.product_id
JOIN dim_store st    ON st.store_id = i.store_id
WHERE i.closing_stock_units <= i.safety_stock_units
ORDER BY i.closing_stock_units, p.product_name
LIMIT 50;


-- Q.19 Stock-out rate by region and year (share of weekly snapshots with zero stock)
SELECT
    d.year,
    st.region,
    ROUND(100.0 * SUM(i.stockout_flag) / COUNT(*), 2) AS stockout_rate_pct
FROM fact_inventory i
JOIN dim_store st ON st.store_id = i.store_id
JOIN dim_date d   ON d.date = i.snapshot_date
GROUP BY d.year, st.region
ORDER BY d.year, st.region;


-- Q.20 Overstocked items (more than 120 days of cover) and the cost tied up
WITH last_snapshot AS
(
    SELECT MAX(snapshot_date) AS snap_date FROM fact_inventory
),
demand AS
(
    SELECT
        product_id,
        store_id,
        SUM(units_sold_proxy) / 91.0 AS daily_demand
    FROM fact_inventory
    WHERE snapshot_date > (SELECT snap_date FROM last_snapshot) - INTERVAL '91 days'
    GROUP BY product_id, store_id
)
SELECT
    p.category,
    COUNT(*)                                              AS overstocked_items,
    SUM(i.closing_stock_units)                            AS units_on_hand,
    ROUND(SUM(i.closing_stock_units * p.unit_cost_nzd), 0) AS stock_value_cost
FROM fact_inventory i
JOIN last_snapshot l ON l.snap_date = i.snapshot_date
JOIN demand d        ON d.product_id = i.product_id AND d.store_id = i.store_id
JOIN dim_product p   ON p.product_id = i.product_id
WHERE d.daily_demand > 0
  AND i.closing_stock_units / d.daily_demand > 120
GROUP BY p.category
ORDER BY stock_value_cost DESC;

-- End of project
