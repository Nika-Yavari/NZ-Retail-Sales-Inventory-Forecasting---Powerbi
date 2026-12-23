<div align="center">

# 🛒 NZ Retail Sales & Inventory Forecasting

### A 5-page Power BI solution that forecasts sales, projects stock and tells the business what to order

![Power BI](https://img.shields.io/badge/Power_BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-100%2B_measures-1F5E3A?style=for-the-badge)
![Python](https://img.shields.io/badge/Python-Data_Simulation-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Status](https://img.shields.io/badge/Status-Complete-8CC63F?style=for-the-badge)

</div>

---

## 📌 Project Overview

A New Zealand retailer needs to answer three questions: **how much will we sell, how long will our stock last, and what should we order now?**

This project answers them end to end in Power BI. It forecasts the next 12 months of revenue, projects stock levels, and turns the results into a prioritised replenishment list and a set of recommendations.

| | |
|---|---|
| **Data** | 500,000 sales lines and 1.57 million weekly stock snapshots (2023 to 2025) |
| **Scope** | 500 products, 20 stores, 6 regions, 5 categories, with suppliers and lead times |
| **Model** | Star schema with 100+ DAX measures |
| **Output** | 5 report pages, 25 KPIs, 1 forecast, 1 order plan |

> **Note:** the dataset is simulated (generated in Python) so that 2023, 2024 and 2025 behave differently: separate trends, seasonality, price and cost inflation, promotions and supply disruptions.

---

## 🎯 Headline Results

| Metric | Result |
|---|---|
| Revenue, 2025 | **$109.8M** (+8.2% vs 2024) |
| Gross margin, 2025 | **32.4%** (up 4.1 pp after a 2024 squeeze) |
| 2026 revenue forecast | **$114.3M** (+4.1%) with a December peak of **$12.7M** |
| Seasonal swing | **1.49x** between the strongest and weakest month |
| Items needing an order | **980** of 10,000 product-store items |
| Suggested order | **$1.27M** (5,417 units) |
| Surplus stock | **$3.07M** tied up in 4,124 overstocked items |

---

## 🖼️ Dashboard Preview

| Page 1: Business Overview | Page 2: Sales Forecast |
|:---:|:---:|
| ![Business Overview](images/page1-business-overview.png) | ![Sales Forecast](images/page2-sales-forecast.png) |

| Page 3: Inventory Forecast | Page 4: Replenishment & Alerts |
|:---:|:---:|
| ![Inventory Forecast](images/page3-inventory-forecast.png) | ![Replenishment](images/page4-replenishment.png) |

---

## 📑 What Is Inside

| Page | Question it answers | Key visuals |
|---|---|---|
| **1. Business Overview** | How did we perform in 2023 to 2025? | Revenue, profit, units, order value, margin; revenue by month, category and region; top 10 products |
| **2. Sales Forecast** | What will we sell in the next 12 months? | Actual vs forecast line with a range band; forecast by region; seasonal index by month |
| **3. Inventory Forecast** | How long will today's stock last? | Stock on hand, value, days of cover; projected stock with reorder and safety lines; cover by category |
| **4. Replenishment & Alerts** | What do we order, how much and from whom? | Reorder list with status colours; items by status; order value by supplier |
| **5. Recommendations** | What should we do about it? | Six prioritised actions, each with its finding and impact |

Every card carries a reference label (for example *"2025: $109.8M · +8.2% vs 2024"*) built with DAX, so no number is typed by hand.

---

## 🧱 Data Model

```mermaid
flowchart LR
    DD[Dim_Date] --> FS[(Fact_Sales)]
    DP[Dim_Product] --> FS
    DS[Dim_Store] --> FS
    DD --> FI[(Fact_Inventory)]
    DP --> FI
    DS --> FI
    SUP[Dim_Supplier] --> DP
    DP --> II[Inventory_Items]
    DS --> II
```

- **Star schema:** four dimensions filter two fact tables. All relationships are many-to-one with a single direction.
- **`Inventory_Items`:** a calculated table with one row per product and store at the last snapshot. Row-level measures (cover, order quantity, status) stay fast and simple.
- **Disconnected helper tables** feed slicers and chart axes: service level, review period, overstock days, growth damping, forecast calendar, stock timeline and recommendations.
- **`_Measures` table:** every measure lives in one place, organised into display folders by page.

---

## 🧮 How the Forecast Works

A simple, explainable model: **a baseline, a growth rate and a seasonal index, multiplied together.**

```
Forecast (month) = Baseline Monthly × (1 + Damped Growth) × Seasonal Index
```

| Part | Meaning |
|---|---|
| Baseline Monthly | Average month of the last 12 months |
| Seasonal Index | How strong a month is against the yearly average (December 1.33, February 0.89) |
| Damped Growth | Last year's growth, reduced by a damping factor so it does not repeat in full |
| Range band | Forecast ± 1.28 × residual variation (an 80% range) |

A back-test on past data gives an error of about **8.1% (MAPE)**, so the dashboard shows a range, not just a line.

---

## 📦 How Replenishment Works

For each of the 10,000 product-store items:

```
Safety Stock  = Z × √(Weekly Demand × Lead Time in Weeks)
Reorder Point = Demand during Lead Time + Safety Stock
Order Up To   = Reorder Point + Review Period × Weekly Demand
Order Qty     = Order Up To − Stock   (only when Stock ≤ Reorder Point)
```

Service level and review period are slicers, so the whole page recalculates when the business changes its policy.

| Status | Rule |
|---|---|
| Out of stock | Stock = 0 |
| Critical | Stock at or below safety stock |
| Low stock | Stock at or below the reorder point |
| Healthy | Everything else |
| Overstock | More than 120 days of cover |

---

## 💡 Selected DAX

**A global date anchor, so "last 12 months" works on any slicer selection**
```dax
Last Sales Date =
CALCULATE (
    MAX ( Fact_Sales[Transaction_Date] ),
    ALL ( Fact_Sales ), ALL ( Dim_Date ), ALL ( Dim_Product ), ALL ( Dim_Store )
)
```

**Forecast for one month**
```dax
Forecast Revenue =
[Baseline Monthly] * ( 1 + [Growth Damped] ) * [Seasonal Index]
```

**Item status, most urgent test first**
```dax
Item Status Code =
VAR s = [Item Stock]
RETURN
    IF (
        ISBLANK ( s ), BLANK (),
        SWITCH (
            TRUE (),
            s = 0, 1,
            s <= [Safety Stock (Items)], 2,
            s <= [Reorder Point (Items)], 3,
            [Item Days of Cover] > [Overstock Days Value], 5,
            4
        )
    )
```

**Stock at the last snapshot only (stock is a snapshot, so it must not be added across weeks)**
```dax
Stock On Hand =
VAR LastSnap = [Last Snapshot Date]
RETURN
    CALCULATE (
        SUM ( Fact_Inventory[Closing_Stock_Units] ),
        ALL ( Dim_Date ),
        TREATAS ( { LastSnap }, Fact_Inventory[Snapshot_Date] )
    )
```

---

## 🔍 Key Insights

- **Growth is profit-led:** 2025 gross profit grew 23.8% against revenue growth of 8.2%, driven by a margin recovery to 32.4%.
- **Auckland is about half of revenue,** but Bay of Plenty (+21.6%) and Canterbury (+16.4%) are forecast to grow fastest.
- **Demand is strongly seasonal:** November and December run 25% to 33% above an average month, so peak-season orders must be placed early.
- **Stock is unbalanced:** 4,124 items are overstocked ($3.07M surplus) while 101 sit at zero stock. Moving stock before buying more is the first move.
- **Forecast units are flat,** so the +4.1% revenue growth comes from price and mix, not volume.

---

## 🛠️ Tech Stack

| Tool | Used for |
|---|---|
| **Power BI Desktop** | Data model, measures, report pages |
| **DAX** | Forecast, stock policy, status logic, dynamic labels |
| **Power Query** | Loading and shaping the source tables |
| **Python (pandas, NumPy)** | Generating the simulated sales and inventory data |

---

## 📁 Repository Structure

```
📦 nz-retail-forecasting-powerbi
 ┣ 📂 data           # Dim_Date, Dim_Product, Dim_Store, Dim_Supplier, Fact_Sales, Fact_Inventory (CSV)
 ┣ 📂 images         # Dashboard screenshots for this README
 ┣ 📂 docs           # KPI and chart guide, DAX guidebook
 ┣ 📜 NZ_Retail_Forecasting.pbix
 ┗ 📜 README.md
```

> Large CSV files may need Git LFS or a download link.

---

## ▶️ How to Use

1. Download the repository.
2. Open `NZ_Retail_Forecasting.pbix` in Power BI Desktop.
3. If asked, point the data source to the `data` folder, then click **Refresh**.
4. Use the **Region**, **Category**, **Service level** and **Review period** slicers to explore.

---

## ⚠️ Limitations

- The data is simulated, so the findings show how the dashboard works, not real business results.
- The forecast is a statistical baseline, not a machine-learning model. It cannot see promotions or new stores.
- Safety stock uses a square-root-of-demand approximation instead of a per-item standard deviation.

---

## 🧠 What I Learned

- Designing a star schema and using calculated tables for snapshot data.
- Writing explainable DAX: filter context, context transition, `TREATAS`, iterators and `VAR`.
- Building a forecast and an order policy from first principles, then validating them against the data generator.
- Turning numbers into prioritised, actionable recommendations.

---

<div align="center">

### 👤 Author

**Nika** · Data & BI Analyst · New Zealand



⭐ If you found this useful, give the repository a star.

</div>

