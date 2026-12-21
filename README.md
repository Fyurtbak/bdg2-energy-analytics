# BDG2 Building Energy Analytics

**Which buildings use more electricity than they should, and what does it cost?**

Team project from the Workintech Data Analyst program, built on the [Building Data Genome 2 (BDG2)](https://github.com/buds-lab/building-data-genome-project-2) dataset: two years (2016–2017) of electricity meter data from 1,636 non-residential buildings at 19 sites, mostly university campuses in North America and Europe.

We learned each building's normal consumption from 2016 and compared 2017 against it. The result is a building scorecard and an 8-page Power BI report. The report ends in an action plan: inspect 10 buildings first.

![Cover](dashboard/01_cover.png)

## Pipeline

```
BDG2 raw meter + weather + metadata
        │
        ▼
BigQuery (raw) ──► dbt (staging → marts) ──► dim_building, fct_building_daily
        │
        ▼
Python / Colab: expected-consumption model per building ──► predictions_daily
        │
        ▼
dbt mart: fct_building_scorecard (expected vs actual 2017, model error, flag)
        │
        ▼
Power BI (~110 DAX measures, 8 pages)
```

| | |
|---|---|
| **Data** | BDG2: hourly electricity meter readings, weather, building metadata (use type, floor area, site) |
| **Warehouse and modelling** | Google BigQuery, dbt |
| **Model** | Python (Colab): LightGBM regression and a simpler baseline model, chosen per building |
| **Reporting** | Power BI (DAX) |

## The story, page by page

### 1. Money is in education, intensity is in healthcare

![Cost and intensity](dashboard/02_cost_and_intensity.png)

Education buildings carry **52%** of the electricity cost, but only because they are big: they make up 43% of the floor area. Per square metre, healthcare is the most intensive (median **173 kWh/m²**): hospitals run 24/7. *The building that costs the most is not the building that wastes the most*, so the analysis has to work building by building.

### 2. The calendar lowers consumption, depending on use

![Calendar effect](dashboard/03_calendar_effect.png)

The typical building uses **12.5% less** on weekends and **13.4% less** on holidays. Offices drop the most (18.5%), lodging hardly at all (2.0%). High weekend use is suspicious in an office and normal in a hotel.

### 3. Temperature: a U-shape that depends on climate

![Temperature effect](dashboard/04_temperature_effect.png)

Below about 18 °C heating drives consumption, above it cooling. 29.6% of buildings use more when it is hot, 24.5% when it is cold, and 45.9% show no clear link. The effect depends on climate: in Washington 55.6% of buildings are cooling-driven, in Cardiff 54.2% are heating-driven. A single linear term would miss the U-shape, so the model treats heating and cooling separately.

### 4. A model of what each building *should* have used

![Expected consumption model](dashboard/05_expected_consumption_model.png)

- **Train on 2016, apply to 2017.** The model never sees 2017.
- Two models per building: **LightGBM** and a **baseline model**. For each building we keep the one with the lower error (LightGBM for 864 buildings, baseline for 559). Selecting per building lowers the median error CV(RMSE) from 22.7% (baseline) and 20.8% (LightGBM) to **19.7%**.
- Across the portfolio, actual 2017 consumption is only 3.2% below the prediction, so the model tracks the seasons. The gaps are concentrated in a few buildings, not spread out.

### 5. 42 buildings use more than 10% too much: about $875K

![Flagged buildings](dashboard/06_flagged_buildings.png)

From 1,505 buildings in the scorecard: 1,423 have a full year → **890** have a reliable model (CV(RMSE) < 25%) → **42** are flagged (actual more than 10% above expected).

- Excess: **6.94 GWh**, costing **≈ $875K** at regional electricity prices.
- The flag rate does not depend on building type (2.6–4.5% in every type; χ² p = 0.84). You cannot target a building *type*; you have to look at individual buildings.
- 29 buildings with a gap above 25% are listed separately, because such large gaps need a data check first.

### 6. 69% of the gap sits in 10 buildings

![Top 10 buildings](dashboard/07_top10_buildings.png)

Ten buildings carry **69%** of the excess cost, and one campus (Berkeley) carries **42%**. Berkeley is not only expensive (its electricity price is 43% higher); it is also first in excess kWh (33%). A few site visits can recover most of the money.

### 7. One building, month by month

![Single building detail](dashboard/08_single_building_detail.png)

The top building ("Bear education Chad") used **13.3% more** than expected (+1,092 MWh, $172K), and the gap stayed above 10% for 9 months. That points to a changed operating schedule, not a one-off fault.

**Monthly alert rule:** raise an alert when the cumulative gap is above 10% for two months in a row. This rule would have caught **41 of the 42** flagged buildings, on average **4.5 months** into the year, instead of waiting for the annual bill.

### 8. Action plan

![Action plan](dashboard/09_action_plan.png)

1. **First 6 weeks:** inspect the top 10 buildings and fix operating hours and settings.
2. **End of quarter:** check whether their gap closed; the remaining 32 buildings serve as the comparison group.
3. **Next quarter:** roll out to the other 32 buildings, with the scorecard refreshed every month.

## Limitations

- **Expected ≠ ideal.** The model learns each building's 2016 behaviour. A building that was already wasteful in 2016 looks "normal".
- **Model error and real change can overlap.** A building whose consumption changes a lot can show a high CV(RMSE) and be excluded as "unreliable" instead of flagged. This is why gaps above 25% get a separate data check.
- **Excess cost is an estimate** based on regional average prices, not actual tariffs.
- Two years of data from mostly university campuses; the results do not automatically transfer to other building stocks.

## Repository structure

```
├── dashboard/                     # Power BI report, page by page (PNG)
├── powerbi/
│   ├── dax_measures.dax           # all report measures, with a page-by-page guide at the top
│   └── calculated_columns.dax     # calculated columns on dim_building
├── sql/
│   └── scorecard_summary.sql      # BigQuery check of the report's headline numbers
└── README.md
```

The Power BI file itself (~60 MB) is not included because of GitHub's file-size limit.

## Team

Tansu Uludağ, Ümit Kargacı, Furkan Yurtbak

**My focus:** the BigQuery + dbt pipeline (together with Tansu Uludağ), the expected-consumption model, and report pages 5–7: flagged buildings, the top-10 analysis, and the single-building view with the monthly alert rule.

## Data citation

Miller, C., Kathirgamanathan, A., Picchetti, B. et al. (2020). The Building Data Genome Project 2, energy meter data from the ASHRAE Great Energy Predictor III competition. *Scientific Data* 7, 368.
