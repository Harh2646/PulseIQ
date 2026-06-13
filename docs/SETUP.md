# PulseIQ — Complete Setup Guide

Follow every step in order. Don't skip ahead.

---

## Prerequisites

Same tools as RetailLens:
- Python 3.10+ with pip
- PostgreSQL 15 + pgAdmin 4
- Power BI Desktop
- Jupyter Notebook

If you already did RetailLens, everything is installed. Skip to Step 1.

---

## Step 1 — Get the Dataset

**Option A — UCI Repository (original source)**
Go to: https://archive.ics.uci.edu/dataset/352/online+retail
Click Download → you get `Online Retail.xlsx`
Open in Excel → File → Save As → CSV → name it `online_retail.csv`
Place in `PulseIQ/data/` folder

**Option B — Kaggle (easier, already CSV)**
Go to: https://www.kaggle.com/datasets/mashlyn/online-retail-ii-uci
Download → extract → rename to `online_retail.csv`
Place in `PulseIQ/data/` folder

**Dataset facts:**
- ~541,909 rows
- UK-based online retailer, 2010–2011
- Columns: InvoiceNo, StockCode, Description, Quantity, InvoiceDate, UnitPrice, CustomerID, Country

---

## Step 2 — Install Extra Python Library

PulseIQ needs one extra library RetailLens didn't:

```bash
pip install squarify
```

squarify draws the treemap chart in the notebook. Everything else is already installed.

---

## Step 3 — Set Up PostgreSQL Database

1. Open pgAdmin 4
2. Right click Databases → Create → Database → name it `pulseiq`
3. Click on pulseiq → Tools → Query Tool
4. Open `sql/00_setup.sql` → Run it
5. Import `data/online_retail.csv` into the transactions table

**Import via pgAdmin:**
Right click `transactions` table → Import/Export Data
- Format: csv
- Header: ON
- Delimiter: comma
- Encoding: LATIN1 (important — this dataset has special characters)

**OR via psql:**
```sql
\COPY transactions(invoice_no,stock_code,description,quantity,
invoice_date,unit_price,customer_id,country)
FROM '/full/path/to/data/online_retail.csv'
DELIMITER ',' CSV HEADER ENCODING 'LATIN1';
```

**Verify:**
```sql
SELECT COUNT(*) FROM transactions;
-- Expected: 541909

SELECT COUNT(*) FROM vw_clean_transactions;
-- Expected: ~397000 after cleaning
```

---

## Step 4 — Run SQL Files in Order

Open each in pgAdmin Query Tool, run, read the output:

| File | What it does | Time |
|------|-------------|------|
| 00_setup.sql | Creates table, loads data, creates clean view | Done above |
| 01_rfm_scoring.sql | Calculates RFM scores and segments — the core query | 2 min |
| 02_segment_analysis.sql | Segment sizes and revenue contribution | 1 min |
| 03_cohort_retention.sql | Monthly cohort retention matrix | 3 min |
| 04_ltv_and_products.sql | Customer LTV tiers + top products | 2 min |
| 05_purchase_behaviour.sql | Day/hour analysis + repeat gap | 2 min |
| 06_master_view.sql | Creates vw_rfm_master for Power BI | 1 min |

**Most important query to understand: 01_rfm_scoring.sql**
Read through the CTEs step by step. This is what interviewers will ask you to explain in detail.

---

## Step 5 — Run the Python Notebook

```bash
# In PulseIQ folder
jupyter notebook
```

Open `notebooks/rfm_analysis.ipynb` → Kernel → Restart & Run All

**What gets generated:**
- `screenshots/eda_segment_treemap.png`
- `screenshots/eda_rfm_distributions.png`
- `screenshots/eda_segment_revenue.png`
- `screenshots/eda_monthly_trend.png`
- `screenshots/eda_rfm_heatmap.png`
- `screenshots/eda_cohort_retention.png`

**And these CSVs in data/processed/:**
- rfm_master.csv
- segment_summary.csv
- monthly_trend.csv
- cohort_retention.csv
- ltv_tiers.csv
- transactions_clean.csv

---

## Step 6 — Build Power BI Dashboard

Follow `dashboard/POWERBI_GUIDE.md` page by page.
4 pages, roughly 4–5 hours total.

---

## Step 7 — Push to GitHub

```bash
git init
git add .
git commit -m "initial commit: PulseIQ customer RFM segmentation"
git branch -M main
git remote add origin https://github.com/YOURUSERNAME/PulseIQ.git
git push -u origin main
```

Make sure before pushing:
- [ ] All 6 SQL files are in sql/ folder
- [ ] Notebook has cell outputs visible (run it first)
- [ ] 4 dashboard screenshots in screenshots/
- [ ] PulseIQ.pbix in dashboard/
- [ ] README looks good on GitHub

---

## Common Errors

**"encoding error" when loading CSV**
→ Use ENCODING 'LATIN1' in your COPY command. This dataset has British pound signs and special characters.

**"division by zero" in RFM query**
→ Already handled with NULLIF() in the SQL. If you still see it, make sure vw_clean_transactions exists.

**pd.qcut duplicate edges error in notebook**
→ Some datasets have many customers with the same frequency. Change to:
`rfm['f_score'] = pd.qcut(rfm['frequency'].rank(method='first'), q=5, labels=[1,2,3,4,5])`
(Already written this way in the notebook)

**Treemap not showing in Power BI**
→ Treemap is a built-in visual but sometimes needs enabling.
Go to: File → Options → Preview Features → check Treemap → restart Power BI
