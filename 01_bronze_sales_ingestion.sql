-- ============================================================================
-- 01_bronze_sales_ingestion.sql
-- Purpose: Set up schemas and ingest raw sales logs, product catalog,
--          sales hierarchy, and monthly rep targets into Bronze.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.sales_bronze;
CREATE SCHEMA IF NOT EXISTS workspace.sales_silver;
CREATE SCHEMA IF NOT EXISTS workspace.sales_gold;

-- 1. Bronze Sales Hierarchy & Monthly Targets (6 Reps, 2 Managers, 6 Regions)
CREATE OR REPLACE TABLE workspace.sales_bronze.raw_sales_targets AS
SELECT * FROM VALUES
  ('REP-01', '  alice chen ',   'MGR-01', 'Marcus Vance', 'North America - East', 120000.00),
  ('REP-02', 'bruno silva',     'MGR-01', 'Marcus Vance', 'North America - West', 135000.00),
  ('REP-03', 'claire dubois',   'MGR-01', 'Marcus Vance', 'Europe - North',       110000.00),
  ('REP-04', 'david okafor',    'MGR-02', 'Elena Rostova','Europe - South',       105000.00),
  ('REP-05', 'elena gomez',     'MGR-02', 'Elena Rostova','Latin America',         95000.00),
  ('REP-06', 'farah al-mansoor','MGR-02', 'Elena Rostova','Asia-Pacific',         125000.00)
AS t(rep_id, rep_name, manager_id, manager_name, region_name, monthly_target_usd);

-- 2. Bronze Product Master (24 Products across 4 Categories)
CREATE OR REPLACE TABLE workspace.sales_bronze.raw_products AS
SELECT * FROM VALUES
  ('PRD-01', 'Core CRM Pro',            'Cloud Software',    450.00, 110.00),
  ('PRD-02', 'Core CRM Enterprise',     'Cloud Software',    950.00, 210.00),
  ('PRD-03', 'ERP Finance Suite',       'Cloud Software',   1200.00, 300.00),
  ('PRD-04', 'ERP Supply Chain',        'Cloud Software',   1100.00, 290.00),
  ('PRD-05', 'HR & Payroll Cloud',      'Cloud Software',    600.00, 150.00),
  ('PRD-06', 'Marketing Automation',    'Cloud Software',    550.00, 140.00),
  ('PRD-07', 'AI Forecasting Add-on',   'Analytics Add-ons', 400.00,  75.00),
  ('PRD-08', 'BI Executive Connector',  'Analytics Add-ons', 250.00,  40.00),
  ('PRD-09', 'Real-Time Data Sync',     'Analytics Add-ons', 350.00,  85.00),
  ('PRD-10', 'Predictive Churn Pack',   'Analytics Add-ons', 500.00,  95.00),
  ('PRD-11', 'Custom API Gateway',      'Analytics Add-ons', 300.00,  60.00),
  ('PRD-12', 'Data Governance Vault',   'Analytics Add-ons', 650.00, 130.00),
  ('PRD-13', '24/7 Priority Support',   'Support Tiers',     300.00, 120.00),
  ('PRD-14', 'Dedicated TAM Package',   'Support Tiers',     800.00, 380.00),
  ('PRD-15', 'SLA 99.99% Uptime',       'Support Tiers',     450.00, 150.00),
  ('PRD-16', 'Security Audit Assist',   'Support Tiers',     500.00, 220.00),
  ('PRD-17', 'Quarterly Health Check',  'Support Tiers',     200.00,  90.00),
  ('PRD-18', 'Legacy Migration Pack',   'Support Tiers',     750.00, 360.00),
  ('PRD-19', 'Admin Bootcamp (5 Seats)','Training',          350.00, 140.00),
  ('PRD-20', 'Executive AI Workshop',   'Training',          600.00, 210.00),
  ('PRD-21', 'SQL & BI Certification',  'Training',          250.00,  80.00),
  ('PRD-22', 'Custom Onboarding Lab',   'Training',          450.00, 190.00),
  ('PRD-23', 'Developer SDK Course',    'Training',          300.00, 100.00),
  ('PRD-24', 'Annual Summit Pass',      'Training',          180.00,  95.00)
AS p(product_id, product_name, category, list_price, unit_cost);

-- 3. Bronze Raw Transactions (1,200 rows spanning 12 months of 2026 + intentional duplicates/nulls)
CREATE OR REPLACE TABLE workspace.sales_bronze.raw_sales_transactions AS
WITH base_seq AS (
  SELECT explode(sequence(1, 1200)) AS seq_id
),
generated_orders AS (
  SELECT
    CONCAT('TXN-', LPAD(CAST(seq_id AS STRING), 5, '0')) AS transaction_id,
    DATE_ADD(DATE '2026-01-01', CAST(MOD(seq_id * 17, 365) AS INT)) AS order_date,
    CONCAT('REP-0', CAST(MOD(seq_id * 7, 6) + 1 AS STRING)) AS rep_id,
    CONCAT('PRD-', LPAD(CAST(MOD(seq_id * 13, 24) + 1 AS STRING), 2, '0')) AS product_id,
    CAST(MOD(seq_id * 5, 12) + 1 AS INT) AS units_sold,
    CASE 
      WHEN MOD(seq_id, 11) = 0 THEN NULL 
      WHEN MOD(seq_id, 4) = 0 THEN 0.10
      WHEN MOD(seq_id, 7) = 0 THEN 0.15
      ELSE 0.00
    END AS discount_pct,
    CURRENT_TIMESTAMP() AS _ingested_at
  FROM base_seq
)
SELECT * FROM generated_orders
UNION ALL
-- Inject 15 duplicate rows to test Silver deduplication
SELECT * FROM generated_orders WHERE transaction_id <= 'TXN-00015';
