# Commercial Sales & Regional Territory Analytics Pipeline in Databricks

An end-to-end data engineering and business intelligence project built in **Databricks SQL** using the **Medallion Architecture** (`Bronze` → `Silver` → `Gold` → `Unity Catalog Metric Views` → `AI/BI Dashboard`). 

This pipeline models **12 months** of commercial sales performance across **24 products**, **6 sales reps**, **2 sales managers**, and **6 global sales regions**, tracking actual revenue against multi-level quota targets (Rep, Manager, and Company) alongside a 4-quadrant product portfolio matrix.

---

## 🏗️ Architecture & Data Flow

```mermaid
flowchart LR
    A[("Raw Sales, Product and Quota Logs")] --> B["workspace.sales_bronze (Raw Ingestion)"]
    B --> C["workspace.sales_silver (Star Schema)"]
    C --> D1["workspace.sales_gold.gold_territory_monthly_performance"]
    C --> D2["workspace.sales_gold.gold_product_scatter_matrix"]
    D1 --> E["workspace.sales_gold.territory_kpi_metrics (Metric View)"]
    E --> F1["Databricks AI/BI Dashboard"]
    D2 --> F1
    E --> F2["Commercial Sales and Territory Performance Genie"]
    D2 --> F2
```


---

## 📂 Repository Structure

| Script | Layer / Purpose | Description |
| :--- | :--- | :--- |
| `01_bronze_sales_ingestion.sql` | **Bronze Layer** (`workspace.sales_bronze`) | Creates schemas and ingests raw 12-month sales transactions (including duplicate IDs and null discounts for quality testing), product catalog, and rep quota targets. |
| `02_silver_star_schema.sql` | **Silver Layer** (`workspace.sales_silver`) | Standardizes text, replaces null discounts, deduplicates orders via `ROW_NUMBER()`, and builds a clean Star Schema (`dim_date`, `dim_product`, `dim_sales_team`, `fact_sales`). |
| `03_gold_sales_marts.sql` | **Gold Layer** (`workspace.sales_gold`) | Builds grain-aligned monthly territory performance tables (with Rep, Manager, and Company targets) and a 24-product quadrant classification matrix. |
| `04_semantic_bi_views.sql` | **Semantic & BI Layer** (`workspace.sales_gold`) | Defines the governed **Unity Catalog Metric View** (`territory_kpi_metrics`) and executive scorecard view (`vw_bi_rep_manager_scorecard`) for BI consumption. |

---

## 📊 Key Metrics & AI/BI Dashboard Visuals

* **Executive KPI Counters:** Tracks **Total Annual Revenue**, **Total Annual Sales Target**, **Quota Attainment (%)**, and **Gross Margin (%)** dynamically across filters.
* **12-Month Manager Performance Trend (Bar Chart):** Compares monthly revenue across all 12 months (`2026-01` to `2026-12`) grouped by **Sales Manager**.
* **Regional & Rep Target Attainment (Grouped Bar Chart):** Contrasts **Actual Revenue** side-by-side against **Sales Targets** across all **6 sales regions** and **6 sales reps**.
* **24-Product Portfolio Matrix (Scatter Plot):** Plots **Total Units Sold** vs. **Realized Unit Profit** across all **24 products**, color-coded into *Stars*, *Cash Cows*, *Question Marks*, and *Dogs*.
* **Rep & Manager Quota Scorecard (Table):** Provides a granular breakdown of orders, units, revenue, target variance, and quota attainment per rep and manager.

---

## 📸 Dashboard Preview

> <img width="1641" height="689" alt="SPO1" src="https://github.com/user-attachments/assets/eb5571e3-3945-43ed-b14f-ca6b331f7cc9" />
> <img width="1646" height="652" alt="SPO2" src="https://github.com/user-attachments/assets/cf723208-49a4-4826-9f67-dc2ecd4935f3" />
> <img width="1621" height="406" alt="SPO3" src="https://github.com/user-attachments/assets/e3173250-784d-41d9-ad38-51e7935b664b" />





---


## 🤖 Commercial Sales & Territory Performance Genie

To support natural-language self-service analytics, the **Commercial Sales & Territory Performance Genie** is connected to both **`workspace.sales_gold.territory_kpi_metrics`** (for governed regional, manager, and rep quota queries) and **`workspace.sales_gold.gold_product_scatter_matrix`** (for 24-product quadrant and margin exploration).

> <img width="1050" height="803" alt="GP024" src="https://github.com/user-attachments/assets/444cec49-0a44-4f02-b6f6-74898bdd99d1" />
<img width="1185" height="422" alt="GP023" src="https://github.com/user-attachments/assets/22d587f5-b201-4d1d-a866-4e68c63fdbde" />
<img width="785" height="814" alt="GP022" src="https://github.com/user-attachments/assets/5df651e2-7056-4378-8a2b-03d474af083e" />
<img width="1055" height="803" alt="GP021" src="https://github.com/user-attachments/assets/3003a25b-6eca-4bfe-9bec-fbe237765225" />


