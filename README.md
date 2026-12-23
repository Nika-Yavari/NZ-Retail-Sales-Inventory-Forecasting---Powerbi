<div align="center">

# 🛒 NZ Retail Sales & Inventory Forecasting

### A Power BI dashboard that reviews three years of sales, forecasts the next 12 months and projects stock levels


</div>

---

## 📌 Project Overview

A New Zealand retailer needs to answer three questions: **how did we perform, how much will we sell next, and how long will our stock last?**

This project answers them in Power BI. It reviews sales for 2023 to 2025, forecasts the next 12 months of revenue, and projects stock levels against reorder and safety-stock lines.

| | |
|---|---|
| **Data** | Simulated NZ retail sales and weekly stock snapshots, 2023 to 2025 (CSV files) |
| **Scope** | 6 regions, 5 categories, products, stores and suppliers |
| **Model** | Star schema with DAX measures for sales, forecast and inventory |
| **Output** | Interactive report with Region and Category slicers on every page |

> **Note:** the dataset is simulated, so 2023, 2024 and 2025 show different trends, seasonality, pricing and promotions. Findings show how the dashboard works, not real business results.

---

## 🎯 Headline Results

| Metric | Result |
|---|---|
| Revenue, 2023 to 2025 | **$302M** |
| Gross profit | **$90M** (29.9% margin) |
| Units sold | **918K** |
| Average order value | **$605** |
| Next 12 months forecast | **$114M**, up 4.1% |
| Forecast units, next 12 months | **328K** |
| Peak forecast month | **December 2026** |
| Seasonal swing | **1.49x** between the strongest and weakest month |

---

## 🖼️ Dashboard Preview

### Page 1: Business Overview
![Business Overview](images/page1-business-overview.png)

### Page 2: Sales Forecast
![Sales Forecast](images/page2-sales-forecast.png)

### Page 3: Inventory Forecast
![Inventory Forecast](images/page3-inventory-forecast.png)

---

## 📑 What Is Inside

| Page | Question it answers | Key visuals |
|---|---|---|
| **1. Business Overview** | How did we perform in 2023 to 2025? | Revenue, gross profit, units, order value, margin; revenue by month, category and region; top 10 products by gross profit |
| **2. Sales Forecast** | What will we sell in the next 12 months? | Actual vs forecast line with a range band; forecast by region; seasonal index by month |
| **3. Inventory Forecast** | How long will today's stock last? | Stock on hand, stock value, days of cover; projected stock with reorder and safety lines |

Every KPI card has a reference label built with DAX (for example *"2025: $109.8M · +8.2% vs 2024"*), so no number is typed by hand.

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
```

- **Star schema:** four dimensions filter two fact tables. Relationships are many-to-one with a single direction.
- **Disconnected helper tables** feed slicers and chart axes, such as service level, forecast calendar and stock timeline.
- **`_Measures` table:** every measure sits in one place, grouped into display folders by page.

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
| Damped Growth | Recent growth, reduced by a damping factor so it does not repeat in full |
| Range band | Forecast ± a residual-based range, shown as the shaded area on the chart |

A back-test on past data gives an error of about **8.1% (MAPE)**, so the chart shows a range, not just a line.

---

## 📦 How Inventory Projection Works

```
Safety Stock  = Z × √(Weekly Demand × Lead Time in Weeks)
Reorder Point = Demand during Lead Time + Safety Stock
Days of Cover = Stock on Hand ÷ Daily Demand
```

The service level (Z) is a slicer, so the safety and reorder lines on the projected-stock chart move when the policy changes.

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

- **Auckland is about half of revenue.** Bay of Plenty (+21.6%) and Canterbury (+16.4%) are forecast to grow fastest in 2026.
- **Demand is seasonal.** November (1.25) and December (1.33) run well above an average month, so peak-season stock must be ready early.
- **Categories moved differently.** Sports & Outdoors and Clothing grew in 2025, while Grocery, the largest category, declined.
- **Forecast growth is modest.** Q1 2026 is forecast about 2.1% above Q1 2025, and the year about 4.1% above the last 12 months.

---

## 🛠️ Tech Stack

| Tool | Used for |
|---|---|
| **Power BI Desktop** | Data model, measures, report pages |
| **DAX** | Forecast, stock policy, dynamic labels |
| **Power Query** | Loading and shaping the source CSV files |

---

## 📁 Repository Structure

```
📦 nz-retail-forecasting-powerbi
 ┣ 📂 data           # Source CSV files
 ┣ 📂 images         # Dashboard screenshots used in this README
 ┣ 📜 NZ_Retail_Forecasting.pbix
 ┗ 📜 README.md
```

---

## ▶️ How to Use

1. Download the repository.
2. Open the `.pbix` file in Power BI Desktop.
3. If asked, point the data source to the `data` folder and click **Refresh**.
4. Use the **Region** and **Category** slicers to explore each page.

---

## ⚠️ Limitations

- The data is simulated, so results are illustrative.
- The forecast is a statistical baseline, not a machine-learning model. It cannot see promotions or new stores.

---

## 🧠 What I Learned

- Designing a star schema and handling snapshot data correctly.
- Writing explainable DAX: filter context, context transition, `TREATAS`, iterators and `VAR`.
- Building a forecast from first principles and validating it with a back-test.
- Turning numbers into clear visuals and reference labels.

---

<div align="center">

### 👤 Author

**Nike** · Data & BI Analyst · New Zealand



</div>

