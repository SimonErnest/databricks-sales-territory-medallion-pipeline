-- ============================================================================
-- 03_gold_sales_marts.sql
-- Purpose: Build pre-aggregated Gold tables for Territory Quota Attainment
--          (Rep, Manager, Total Targets) and 24-Product Scatter Plot Analysis.
-- ============================================================================

-- 1. Gold Mart: Monthly Rep, Manager & Regional Performance vs. Targets
CREATE OR REPLACE TABLE workspace.sales_gold.gold_territory_monthly_performance AS
WITH rep_month_grid AS (
  SELECT
    dt.month_key,
    dt.month_start,
    dt.year_month,
    dt.month_short,
    dt.month_num,
    dt.quarter,
    st.rep_id,
    st.rep_name,
    st.manager_id,
    st.manager_name,
    st.region_name,
    st.monthly_target_usd AS rep_monthly_target
  FROM workspace.sales_silver.dim_date dt
  CROSS JOIN workspace.sales_silver.dim_sales_team st
),
actuals_agg AS (
  SELECT
    month_key,
    rep_id,
    COUNT(DISTINCT transaction_id) AS total_orders,
    SUM(units_sold) AS total_units,
    SUM(net_revenue) AS actual_revenue,
    SUM(gross_profit) AS actual_profit
  FROM workspace.sales_silver.fact_sales
  GROUP BY month_key, rep_id
)
SELECT
  g.month_key,
  g.month_start,
  g.year_month,
  g.month_short,
  g.month_num,
  g.quarter,
  g.rep_id,
  g.rep_name,
  g.manager_id,
  g.manager_name,
  g.region_name,
  COALESCE(a.total_orders, 0) AS total_orders,
  COALESCE(a.total_units, 0) AS total_units,
  COALESCE(a.actual_revenue, 0.00) AS actual_revenue,
  COALESCE(a.actual_profit, 0.00) AS actual_profit,
  -- Targets at Rep, Manager, and Company levels
  g.rep_monthly_target,
  SUM(g.rep_monthly_target) OVER (PARTITION BY g.month_key, g.manager_id) AS manager_monthly_target,
  SUM(g.rep_monthly_target) OVER (PARTITION BY g.month_key) AS company_monthly_target,
  ROUND((COALESCE(a.actual_revenue, 0.00) / g.rep_monthly_target) * 100, 1) AS rep_quota_attainment_pct
FROM rep_month_grid g
LEFT JOIN actuals_agg a
  ON g.month_key = a.month_key
 AND g.rep_id = a.rep_id;

-- 2. Gold Mart: 24-Product Performance Matrix (For Scatter Plot)
CREATE OR REPLACE TABLE workspace.sales_gold.gold_product_scatter_matrix AS
WITH product_stats AS (
  SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.list_price,
    p.unit_cost,
    SUM(f.units_sold) AS total_units_sold,
    SUM(f.net_revenue) AS total_revenue,
    SUM(f.gross_profit) AS total_profit,
    ROUND(SUM(f.gross_profit) / NULLIF(SUM(f.units_sold), 0), 2) AS realized_unit_profit,
    ROUND((SUM(f.gross_profit) / NULLIF(SUM(f.net_revenue), 0)) * 100, 1) AS gross_margin_pct
  FROM workspace.sales_silver.dim_product p
  LEFT JOIN workspace.sales_silver.fact_sales f
    ON p.product_id = f.product_id
  GROUP BY p.product_id, p.product_name, p.category, p.list_price, p.unit_cost
),
benchmarks AS (
  SELECT
    AVG(total_units_sold) AS avg_units,
    AVG(realized_unit_profit) AS avg_unit_profit
  FROM product_stats
)
SELECT
  s.*,
  CASE
    WHEN s.total_units_sold >= b.avg_units AND s.realized_unit_profit >= b.avg_unit_profit THEN 'Star (High Vol / High Margin)'
    WHEN s.total_units_sold >= b.avg_units AND s.realized_unit_profit <  b.avg_unit_profit THEN 'Cash Cow (High Vol / Low Margin)'
    WHEN s.total_units_sold <  b.avg_units AND s.realized_unit_profit >= b.avg_unit_profit THEN 'Question Mark (Low Vol / High Margin)'
    ELSE 'Dog (Low Vol / Low Margin)'
  END AS product_quadrant
FROM product_stats s
CROSS JOIN benchmarks b;
