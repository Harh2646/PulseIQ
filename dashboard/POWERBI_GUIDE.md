# PulseIQ — Power BI Dashboard Build Guide

## What you'll build: 4 pages

| Page | Name | Key Visuals |
|------|------|-------------|
| 1 | Customer Intelligence Hub | KPI cards, segment treemap, LTV donut |
| 2 | RFM Segment Deep Dive | Segment bar charts, RFM heatmap, scatter |
| 3 | Cohort & Retention | Cohort heatmap, monthly trend, retention line |
| 4 | Geographic & Product Intel | Country map, top products, basket analysis |

---

## Step 1 — Load Data into Power BI

Open Power BI Desktop → Get Data → Text/CSV → load these files one by one:

| File | Table name in Power BI |
|------|------------------------|
| data/processed/rfm_master.csv | rfm_master |
| data/processed/segment_summary.csv | segment_summary |
| data/processed/monthly_trend.csv | monthly_trend |
| data/processed/cohort_retention.csv | cohort_retention |
| data/processed/ltv_tiers.csv | ltv_tiers |
| data/processed/transactions_clean.csv | transactions |

---

## Step 2 — Create DAX Measures

Go to rfm_master table → New Measure for each:

```dax
Total Customers = DISTINCTCOUNT(rfm_master[customerid])

Total Revenue = SUM(rfm_master[monetary])

Avg RFM Score = AVERAGE(rfm_master[rfm_score])

Avg Order Value = AVERAGE(rfm_master[monetary])

Champions Count =
CALCULATE(
    COUNT(rfm_master[customerid]),
    rfm_master[segment] = "Champions"
)

Champions Revenue Share =
DIVIDE(
    CALCULATE(SUM(rfm_master[monetary]), rfm_master[segment] = "Champions"),
    SUM(rfm_master[monetary]),
    0
) * 100

At Risk Count =
CALCULATE(
    COUNT(rfm_master[customerid]),
    rfm_master[segment] = "At Risk"
)

At Risk Revenue =
CALCULATE(
    SUM(rfm_master[monetary]),
    rfm_master[segment] = "At Risk"
)

Avg Recency Days = AVERAGE(rfm_master[recency])

High Value Customers =
CALCULATE(
    COUNT(rfm_master[customerid]),
    rfm_master[ltv_tier] IN {"Platinum", "Gold"}
)
```

---

## Step 3 — Build Page 1: Customer Intelligence Hub

**Layout:**
```
┌──────────┬──────────┬──────────┬──────────┐
│ Total    │Champions │ At Risk  │ Avg RFM  │  ← KPI Cards
│ Customers│  Count   │  Count   │  Score   │
├──────────┴──────────┴──────────┴──────────┤
│                                            │
│         Segment Treemap                    │  ← Middle (big)
│    (size = customers, color = revenue)     │
│                                            │
├─────────────────────┬──────────────────────┤
│  LTV Tier Donut     │  Segment Revenue     │
│  (Platinum/Gold...) │  Bar Chart           │
└─────────────────────┴──────────────────────┘
```

**Step by step:**

1. **KPI Cards (top row — 4 cards)**
   - Insert → Card
   - Card 1: Total Customers measure
   - Card 2: Champions Count measure
   - Card 3: At Risk Count measure
   - Card 4: Avg RFM Score measure
   - Format each: font size 28, bold value, small label underneath
   - Give At Risk card a red accent color — it draws attention

2. **Segment Treemap (centre — largest visual)**
   - Insert → Treemap
   - Category: segment (from rfm_master)
   - Values: Total Customers measure
   - Color saturation: Total Revenue measure
   - Tooltips: Add Avg RFM Score, Avg Order Value
   - This is your hero visual — make it take up 50% of the page

3. **LTV Tier Donut Chart (bottom left)**
   - Insert → Donut chart
   - Legend: ltv_tier
   - Values: Total Customers
   - Custom colors: Platinum=#1D4ED8, Gold=#D97706, Silver=#6B7280, Bronze=#92400E
   - Data labels: ON, show percentage

4. **Segment Revenue Bar (bottom right)**
   - Insert → Clustered bar chart
   - Y-axis: segment
   - X-axis: Total Revenue
   - Sort descending by revenue
   - Conditional format bars: Champions = dark blue, At Risk = red, Lost = gray

5. **Slicers**
   - Country slicer (top right corner)
   - LTV tier slicer

---

## Step 4 — Build Page 2: RFM Segment Deep Dive

1. **RFM Score Distribution (3 small bar charts side by side)**
   - Chart 1: r_score distribution (1–5 on x-axis, count on y-axis)
   - Chart 2: f_score distribution
   - Chart 3: m_score distribution
   - These show how evenly customers are distributed across scores

2. **Segment Comparison Table**
   - Insert → Matrix or Table
   - Rows: segment
   - Columns: customer_count, avg_revenue, avg_frequency, avg_recency_days, avg_rfm_score
   - Sort by avg_rfm_score descending
   - Add conditional formatting to avg_rfm_score column (color scale)

3. **RFM Scatter Plot**
   - Insert → Scatter chart
   - X-axis: recency (average)
   - Y-axis: monetary (average)
   - Size: frequency (average)
   - Details/play axis: segment
   - This shows all 3 RFM dimensions at once — very impressive visual

4. **Champions vs At Risk side by side bar**
   - Filter to just these 2 segments
   - Compare avg recency, frequency, monetary side by side
   - Shows clearly what separates your best from your most at-risk

---

## Step 5 — Build Page 3: Cohort & Retention

1. **Cohort Retention Heatmap**
   - Load cohort_retention.csv
   - Insert → Matrix visual
   - Rows: cohort_month
   - Columns: months 0–11 (month_index)
   - Values: retention rate %
   - Conditional formatting: color scale from red (0%) to green (100%)
   - This is the most technically impressive visual on the dashboard

2. **Monthly Revenue + Customer Trend**
   - Dual-axis line/bar chart from monthly_trend.csv
   - Bars: revenue
   - Line: active customers (secondary axis)
   - Shows whether revenue growth is from more customers or higher spend per customer

3. **Month-1 Retention KPI Card**
   - Create a measure: average retention at month 1
   - Show as a big number — benchmark is 20–30% for healthy e-commerce
   - Add a goal line or color code it

4. **Segment trend over time** (if data allows)
   - Line chart: month on x-axis
   - Multiple lines: one per segment showing customer count over time

---

## Step 6 — Build Page 4: Geographic & Product Intel

1. **Country Revenue Map**
   - Insert → Map or Filled Map
   - Location: country
   - Size/Color: Total Revenue
   - The UK bubble will dominate — that's expected and correct

2. **Top 10 Countries Bar**
   - Horizontal bar: country vs revenue
   - Filter: Top 10 by revenue
   - Data labels showing revenue amount

3. **Top 20 Products Table**
   - From transactions table
   - Columns: description, times_ordered, total_units, total_revenue
   - Sort by revenue desc
   - Top N filter: Top 20

4. **Basket Size Distribution**
   - Create a basket_value column in Power Query:
     Group by invoiceno → sum of revenue
   - Then histogram of basket values
   - Shows typical order size — useful for pricing decisions

---

## Step 7 — Formatting & Polish

**Color palette for segments (use consistently):**
```
Champions          → #1D4ED8  (dark blue)
Loyal Customers    → #2563EB  (blue)
Potential Loyalists→ #3B82F6  (lighter blue)
New Customers      → #22C55E  (green)
At Risk            → #EF4444  (red)
Cannot Lose Them   → #DC2626  (dark red)
Lost               → #6B7280  (gray)
About To Sleep     → #F59E0B  (amber)
Needs Attention    → #D97706  (dark amber)
Recent Customers   → #10B981  (teal)
```

**Page formatting:**
- Background: #F8FAFC (very light gray)
- Card backgrounds: #FFFFFF (white)
- Page title: font size 18, bold, left aligned
- Subtitle: font size 11, #64748B gray
- Remove all visual borders
- Use consistent 8px padding between visuals

---

## Step 8 — Screenshots

Take one screenshot per page:
- `screenshots/page1_intelligence_hub.png`
- `screenshots/page2_rfm_deep_dive.png`
- `screenshots/page3_cohort_retention.png`
- `screenshots/page4_geo_products.png`

Use Windows: `Win + Shift + S` → drag over dashboard → paste into Paint → save as PNG

Save the Power BI file as: `dashboard/PulseIQ.pbix`

---

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Treemap shows blank | Make sure segment column has no nulls — filter them out |
| Map not showing countries | Check country column — it may say "United Kingdom" not "UK" |
| Cohort heatmap looks wrong | Pivot the data in Power Query: Transform → Pivot Column |
| DAX measure shows blank | Wrap calculation in CALCULATE and check filter context |
| Scatter chart too dense | Filter to top 500 customers by monetary value |
