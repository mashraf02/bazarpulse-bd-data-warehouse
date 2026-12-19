# BazarPulse BD

**A Bangladesh commodity price data warehouse and BI dashboard.**
BazarPulse BD collects daily retail and wholesale prices of everyday commodities (rice, oil, vegetables, fish, eggs and more) in Dhaka, cleans them, models them into a star schema in PostgreSQL, and presents them in a Power BI dashboard.

![BazarPulse BD Power BI dashboard](docs/powerbi-ss.png)

*Page 1 of the Power BI report: category and price-type slicers, an average-price bar chart, a retail-vs-wholesale spread table, and summary cards (example view with one category selected).*

---

## Table of contents

1. [What this project does](#1-what-this-project-does)
2. [Architecture (Medallion)](#2-architecture-medallion)
3. [Tech stack](#3-tech-stack)
4. [Data sources](#4-data-sources)
5. [Database layers in detail](#5-database-layers-in-detail)
6. [The Power BI dashboard](#6-the-power-bi-dashboard)
7. [How to run it](#7-how-to-run-it)
8. [Project structure](#8-project-structure)
9. [Current limitations](#9-current-limitations)
10. [Roadmap](#10-roadmap)
11. [Author](#11-author)

---

## 1. What this project does

Food prices matter a great deal in Bangladesh, but the numbers are scattered across pages and reports that are hard to analyse. BazarPulse BD turns them into a single, clean, queryable warehouse so that questions like these can be answered with one query or one click:

- What is the latest retail and wholesale price of each commodity in Dhaka?
- How big is the gap between the retail and the wholesale price (the spread)?
- Which commodities have the largest spread?
- How do prices change day over day, and against a 7-day average? (needs price history, see [Roadmap](#10-roadmap))

---

## 2. Architecture (Medallion)

The project follows the **Medallion architecture**: data moves through three layers, getting cleaner and more business-ready at each step.

```
   Data sources                Bronze                  Silver                    Gold                   Consumption
 ----------------        ---------------        -----------------        ----------------------      ----------------
  DAM daily prices  --->   raw, as loaded  --->  cleaned, typed,   --->   star schema:            --->  Power BI
  World Bank data          (no changes)          de-duplicated,           dim_date                      dashboard
                                                 English names,           dim_commodity                 (FastAPI planned)
                                                 quality-checked          fact_price + views
```

| Layer | Purpose | Main objects |
|-------|---------|--------------|
| **Bronze** | Keep the raw data exactly as it arrived, so any later step can be re-run. | Raw tables loaded from the sources |
| **Silver** | Clean and standardise: proper data types, Bengali item names mapped to English, categories and units, duplicates removed, quality checks. | `silver.commodity_map`, `silver.dam_prices` |
| **Gold** | Business-ready star schema for analytics and reporting. | `gold.dim_date`, `gold.dim_commodity`, `gold.fact_price`, and four views |

---

## 3. Tech stack

- **PostgreSQL** for the warehouse (schemas `bronze`, `silver`, `gold`)
- **Python** for ingestion
- **SQL** for transformations (the Gold layer is pure SQL)
- **Power BI Desktop** for the dashboard
- **FastAPI** for a planned API on top of the Gold views
- **Git / Git Bash** on Windows for version control and running everything from the terminal

---

## 4. Data sources

| Source | What it provides |
|--------|------------------|
| **DAM** (Department of Agricultural Marketing) daily prices | Daily retail and wholesale price ranges (min / max) for commodities in Dhaka, with Bengali item names |
| **World Bank** | Macro-level indicator data used for context |

Bengali item names from the DAM source are mapped to English names, categories, variants and units through `silver.commodity_map`.

---

## 5. Database layers in detail

### 5.1 Silver layer

**`silver.commodity_map`** is the lookup table that translates raw DAM item names.

| Column | Meaning |
|--------|---------|
| `item_raw` | Original Bengali item name (primary key) |
| `commodity_key` | Unique slug, e.g. `rice_brri34_aromatic` |
| `item_en` | English name, e.g. `Rice` |
| `category` | Category, e.g. `Pulses`, `Fish`, `Edibleoil` |
| `variant` | Variety or detail, e.g. `coarse`, `loose`, `imported` |
| `unit` / `unit_qty` | Unit of sale (`kg`, `piece`) and quantity |
| `item_norm` | Normalised name used for matching |

**`silver.dam_prices`** holds the cleaned prices.

| Column | Meaning |
|--------|---------|
| `report_date` | Date of the price report |
| `price_type` | `retail` or `wholesale` |
| `commodity_key`, `item_en`, `category`, `variant`, `unit`, `unit_qty` | Commodity details (from the mapping) |
| `price_min`, `price_max`, `price_mid` | Price range and midpoint as published |
| `price_min_per_unit`, `price_max_per_unit`, `price_mid_per_unit` | Same prices normalised per single unit |

### 5.2 Gold layer (star schema)

```
            gold.dim_date                          gold.dim_commodity
            --------------                         -------------------
            date_key (PK)  <-----+          +----> commodity_id (PK)
            full_date            |          |      commodity_key (unique)
            year, quarter        |          |      commodity_name
            month, month_name    |          |      category, variant
            day, day_name        |          |      unit, unit_qty
            is_weekend           |          |
                                 |          |
                          gold.fact_price   |
                          ----------------- |
                          date_key (FK) ----+
                          commodity_id (FK) +
                          price_type
                          price_min, price_max, price_mid
                          price_min_per_unit
                          price_max_per_unit
                          price_mid_per_unit
```

- **`gold.dim_date`**: one row per day from 2020-01-01 to 2030-12-31 (4,018 rows). `is_weekend` is true for **Friday and Saturday**, the weekend in Bangladesh.
- **`gold.dim_commodity`**: one row per commodity, built from `silver.commodity_map`, with an integer `commodity_id` for fast joins.
- **`gold.fact_price`**: one row per **date + commodity + price type**, with all price measures. Its primary key is `(date_key, commodity_id, price_type)`, with foreign keys to both dimensions.

**Gold views** (used by Power BI and the planned API):

| View | Purpose |
|------|---------|
| `gold.v_prices` | Flat view joining the fact and both dimensions |
| `gold.v_latest_prices` | Only the most recent date |
| `gold.v_retail_wholesale_spread` | Retail vs wholesale per commodity and date, with `spread` and `spread_pct` |
| `gold.v_price_trends` | Day-over-day change (`change_1d`, `change_1d_pct`) and 7-day average (`avg_7d`) |

---

## 6. The Power BI dashboard

The screenshot at the top of this README shows Page 1 of `docs/BazarPulse_BD.pbix`.

### What is on the page

| Visual | Fields | What it tells you |
|--------|--------|-------------------|
| **Category slicer** | `dim_commodity[category]` | Pick one category (Fish, Vegetables, ...). Filters the whole page. |
| **Price type slicer** | `fact_price[price_type]` | Switch between retail and wholesale. |
| **Bar chart "Avg Price"** | Commodity label, `Avg Price` | Average price per unit of each commodity in the selected category. |
| **Table** | `v_retail_wholesale_spread`: commodity, variant, `retail_mid`, `wholesale_mid`, `spread_pct` | Retail vs wholesale prices side by side; sort by `spread_pct` to find the biggest gaps. |
| **Cards** | `Retail Avg`, `Wholesale Avg`, `Spread %` | Summary for the selected category. |

### Data model

Power BI imports six Gold objects and uses these relationships (many-to-one, single direction):

- `fact_price[date_key]` to `dim_date[date_key]`
- `fact_price[commodity_id]` to `dim_commodity[commodity_id]`
- `v_retail_wholesale_spread[commodity_key]` to `dim_commodity[commodity_key]` (so the category slicer also filters the table)

`dim_date` is marked as the date table using `full_date`.

### DAX measures

```DAX
Avg Price     = AVERAGE('gold fact_price'[price_mid_per_unit])

Retail Avg    = CALCULATE([Avg Price], 'gold fact_price'[price_type] = "retail")

Wholesale Avg = CALCULATE([Avg Price], 'gold fact_price'[price_type] = "wholesale")

Spread        = [Retail Avg] - [Wholesale Avg]

Spread %      = DIVIDE([Spread], [Wholesale Avg])
```

A calculated column on `dim_commodity` builds a readable label that shows the variant only when it exists:

```DAX
Label = 'gold dim_commodity'[commodity_name]
        & IF(ISBLANK('gold dim_commodity'[variant]), "", " (" & 'gold dim_commodity'[variant] & ")")
```

### How to read the cards

The cards average over whatever is selected. Use them with **one category selected**. Averaging across all categories mixes very different items (for example beef at about 790 with garlic at about 140) and means little.

---

## 7. How to run it

### Prerequisites

- PostgreSQL running locally, with a database named `bazarpulse`
- Python (with a virtual environment) for the ingestion scripts
- Power BI Desktop (Windows) to open the dashboard
- Git Bash (or any bash shell) with `psql` on the PATH

### Step 1: Clone and enter the project

```bash
git clone https://github.com/mashraf02/bazarpulse-bd-data-warehouse.git
cd bazarpulse-bd-data-warehouse
```

### Step 2: Set up the terminal session

```bash
export PGCLIENTENCODING=UTF8     # so Bengali text is handled correctly
export PAGER=cat                 # stop psql from pausing on long output
export PGPASSWORD='your_password'
```

### Step 3: Load Bronze and Silver

Run the DAM ingestion script (`python ingestion/ingest_dam_home.py`), which saves the page and writes `data/samples/dam/dam_items.csv`, then run the Silver SQL to build `silver.commodity_map` and `silver.dam_prices`.

Check that Silver is ready:

```bash
psql -U postgres -d bazarpulse -c "SELECT COUNT(*), MIN(report_date), MAX(report_date) FROM silver.dam_prices;"
```

### Step 4: Build the Gold layer

```bash
psql -U postgres -d bazarpulse -f sql/gold/01_dims.sql
psql -U postgres -d bazarpulse -f sql/gold/02_fact_price.sql
psql -U postgres -d bazarpulse -f sql/gold/03_views.sql
```

| File | Creates |
|------|---------|
| `sql/gold/01_dims.sql` | `gold.dim_date`, `gold.dim_commodity` |
| `sql/gold/02_fact_price.sql` | `gold.fact_price` with keys and index |
| `sql/gold/03_views.sql` | the four Gold views |

### Step 5: Validate the Gold layer

The fact table must have the same number of rows as Silver, and no Silver commodity may be missing from the dimension:

```bash
psql -U postgres -d bazarpulse -c "SELECT (SELECT COUNT(*) FROM silver.dam_prices) AS silver_rows, (SELECT COUNT(*) FROM gold.fact_price) AS fact_rows;"

psql -U postgres -d bazarpulse -c "SELECT s.commodity_key FROM silver.dam_prices s LEFT JOIN gold.dim_commodity c USING (commodity_key) WHERE c.commodity_key IS NULL LIMIT 5;"
```

Expected: both row counts are equal, and the second query returns **0 rows**.

Preview some data:

```bash
psql -U postgres -d bazarpulse -c "SELECT commodity_name, variant, retail_mid, wholesale_mid, spread_pct FROM gold.v_retail_wholesale_spread ORDER BY spread_pct DESC LIMIT 10;"
```

### Step 6: Open the dashboard

1. Open `docs/BazarPulse_BD.pbix` in Power BI Desktop.
2. If asked for credentials, choose the **Database** tab and enter your PostgreSQL user and password. Server: `localhost:5432`, database: `bazarpulse`.
3. If Power BI shows an *Encryption Support* message, click **OK**. A local PostgreSQL has no SSL, and the connection never leaves your machine.
4. Click **Refresh** to load the latest Gold data.

---

## 8. Project structure

```
BazarPulse-BD/
├── docs/
│   ├── image.png              # dashboard screenshot (shown in this README)
│   └── BazarPulse_BD.pbix     # Power BI report
├── sql/
│   └── gold/
│       ├── 01_dims.sql        # dim_date, dim_commodity
│       ├── 02_fact_price.sql  # fact_price
│       └── 03_views.sql       # Gold views
└── README.md
```

The repository also contains the ingestion code and the Bronze/Silver SQL.

---

## 9. Current limitations

- **Only a short price history.** The DAM source used so far gives the latest day, so the fact table currently holds one day of data (70 rows). Trend views (`v_price_trends`) and line charts fill in as history is collected.
- **A commodity name is not unique.** For example, "Soybean oil" appears for several pack types. Always use `commodity_key`, or the name together with `variant`, to tell them apart.
- **Mixed units.** `price_mid_per_unit` is per kg for most items but per piece for eggs. Do not compare averages across categories with different units.
- **Dhaka only.** The data covers Dhaka markets, not the whole country.

---

## 10. Roadmap

- [x] Bronze and Silver layers
- [x] Gold star schema (`dim_date`, `dim_commodity`, `fact_price`) and validation
- [x] Gold views for reporting
- [x] Power BI report, page 1
- [ ] Daily scheduled ingestion, or historical backfill, to build price history
- [ ] Trend page in Power BI (day-over-day change, 7-day average)
- [ ] FastAPI endpoints on top of the Gold views
- [ ] Add World Bank indicators to the dashboard for macro context

---

## 11. Author

**S M Mashraful Islam**: Computer Science undergraduate at Independent University Bangladesh (IUB), working across machine learning, data engineering and analytics.
