-- ============================================================================
-- 04_semantic_bi_views.sql
-- Purpose: Create governed Unity Catalog Metric View and BI-ready views for
--          Databricks AI/BI Dashboards (Counters, Bar Graphs, Scatter Plot).
-- ============================================================================

-- 1. Governed Unity Catalog Metric View for Territory & Target KPIs
CREATE OR REPLACE VIEW workspace.sales_gold.territory_kpi_metrics
WITH METRICS
LANGUAGE YAML
AS $$
  version: 1.1
  source: workspace.sales_gold.gold_territory_monthly_performance
  dimensions:
    - name: Year Month
      expr: year_month
    - name: Month Short
      expr: month_short
    - name: Month Number
      expr: month_num
    - name: Quarter
      expr: quarter
    - name: Sales Region
      expr: region_name
    - name: Sales Manager
      expr: manager_name
    - name: Sales Rep
      expr: rep_name
  measures:
    - name: Total Actual Revenue
      expr: SUM(actual_revenue)
    - name: Total Sales Target
      expr: SUM(rep_monthly_target)
    - name: Target Variance
      expr: SUM(actual_revenue) - SUM(rep_monthly_target)
    - name: Quota Attainment Pct
      expr: (SUM(actual_revenue) / NULLIF(SUM(rep_monthly_target), 0)) * 100
    - name: Total Gross Profit
      expr: SUM(actual_profit)
    - name: Gross Margin Pct
      expr: (SUM(actual_profit) / NULLIF(SUM(actual_revenue), 0)) * 100
    - name: Total Units Sold
      expr: SUM(total_units)
    - name: Total Orders
      expr: SUM(total_orders)
$$;

-- 2. BI View: Rep & Manager Target Scorecard Table
CREATE OR REPLACE VIEW workspace.sales_gold.vw_bi_rep_manager_scorecard AS
SELECT
  manager_name AS `Sales Manager`,
  region_name AS `Region`,
  rep_name AS `Sales Rep`,
  SUM(actual_revenue) AS `Actual Revenue`,
  SUM(rep_monthly_target) AS `Annual Sales Target`,
  SUM(actual_revenue) - SUM(rep_monthly_target) AS `Variance ($)`,
  ROUND((SUM(actual_revenue) / SUM(rep_monthly_target)) * 100, 1) AS `Quota Attainment (%)`,
  SUM(actual_profit) AS `Gross Profit`,
  SUM(total_units) AS `Units Sold`
FROM workspace.sales_gold.gold_territory_monthly_performance
GROUP BY manager_name, region_name, rep_name
ORDER BY `Actual Revenue` DESC;
