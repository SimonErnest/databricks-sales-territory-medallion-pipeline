-- ============================================================================
-- 02_silver_star_schema.sql
-- Purpose: Deduplicate, standardize, and model cleaned Dimension and Fact
--          tables in the Silver layer.
-- ============================================================================

-- 1. Dimension: Date (12 Months of 2026)
CREATE OR REPLACE TABLE workspace.sales_silver.dim_date AS
WITH months AS (
  SELECT explode(sequence(DATE '2026-01-01', DATE '2026-12-01', INTERVAL 1 MONTH)) AS month_start
)
SELECT
  CAST(DATE_FORMAT(month_start, 'yyyyMM') AS INT) AS month_key,
  month_start,
  DATE_FORMAT(month_start, 'yyyy-MM') AS year_month,
  DATE_FORMAT(month_start, 'MMM') AS month_short,
  MONTH(month_start) AS month_num,
  CONCAT('Q', QUARTER(month_start)) AS quarter
FROM months;

-- 2. Dimension: Product (24 Products with Unit Margin)
CREATE OR REPLACE TABLE workspace.sales_silver.dim_product AS
SELECT
  TRIM(product_id) AS product_id,
  TRIM(product_name) AS product_name,
  TRIM(category) AS category,
  CAST(list_price AS DECIMAL(10,2)) AS list_price,
  CAST(unit_cost AS DECIMAL(10,2)) AS unit_cost,
  CAST(list_price - unit_cost AS DECIMAL(10,2)) AS standard_unit_profit
FROM workspace.sales_bronze.raw_products;

-- 3. Dimension: Sales Team (6 Reps, 2 Managers, 6 Regions + Annual Targets)
CREATE OR REPLACE TABLE workspace.sales_silver.dim_sales_team AS
SELECT
  TRIM(rep_id) AS rep_id,
  INITCAP(TRIM(rep_name)) AS rep_name,
  TRIM(manager_id) AS manager_id,
  INITCAP(TRIM(manager_name)) AS manager_name,
  TRIM(region_name) AS region_name,
  CAST(monthly_target_usd AS DECIMAL(12,2)) AS monthly_target_usd,
  CAST(monthly_target_usd * 12 AS DECIMAL(12,2)) AS annual_target_usd
FROM workspace.sales_bronze.raw_sales_targets;

-- 4. Fact: Cleaned & Deduplicated Sales Transactions
CREATE OR REPLACE TABLE workspace.sales_silver.fact_sales AS
WITH deduplicated AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY transaction_id ORDER BY _ingested_at DESC) AS rn
  FROM workspace.sales_bronze.raw_sales_transactions
)
SELECT
  d.transaction_id,
  d.order_date,
  CAST(DATE_FORMAT(d.order_date, 'yyyyMM') AS INT) AS month_key,
  d.rep_id,
  d.product_id,
  d.units_sold,
  COALESCE(d.discount_pct, 0.00) AS discount_pct,
  p.list_price,
  p.unit_cost,
  CAST(d.units_sold * p.list_price * (1 - COALESCE(d.discount_pct, 0.00)) AS DECIMAL(12,2)) AS net_revenue,
  CAST(d.units_sold * p.unit_cost AS DECIMAL(12,2)) AS total_cogs,
  CAST((d.units_sold * p.list_price * (1 - COALESCE(d.discount_pct, 0.00))) - (d.units_sold * p.unit_cost) AS DECIMAL(12,2)) AS gross_profit
FROM deduplicated d
INNER JOIN workspace.sales_silver.dim_product p
  ON d.product_id = p.product_id
WHERE d.rn = 1;
