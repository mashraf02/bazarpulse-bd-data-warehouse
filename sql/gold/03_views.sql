-- Flat view for Power BI / API: one row per date, commodity, price type
CREATE OR REPLACE VIEW gold.v_prices AS
SELECT
    d.full_date, d.year, d.month, d.month_name, d.day_name,
    c.commodity_key, c.commodity_name, c.variant, c.category, c.unit,
    f.price_type,
    f.price_min, f.price_max, f.price_mid,
    f.price_mid_per_unit
FROM gold.fact_price f
JOIN gold.dim_date d      USING (date_key)
JOIN gold.dim_commodity c USING (commodity_id);

-- Latest price per commodity and type
CREATE OR REPLACE VIEW gold.v_latest_prices AS
SELECT * FROM gold.v_prices
WHERE full_date = (SELECT MAX(full_date) FROM gold.v_prices);

-- Retail vs wholesale spread on each date
CREATE OR REPLACE VIEW gold.v_retail_wholesale_spread AS
SELECT
    r.full_date, r.commodity_key, r.commodity_name, r.variant, r.category,
    r.price_mid_per_unit AS retail_mid,
    w.price_mid_per_unit AS wholesale_mid,
    r.price_mid_per_unit - w.price_mid_per_unit AS spread,
    ROUND(100.0 * (r.price_mid_per_unit - w.price_mid_per_unit)
          / NULLIF(w.price_mid_per_unit, 0), 1) AS spread_pct
FROM gold.v_prices r
JOIN gold.v_prices w
  ON w.full_date = r.full_date
 AND w.commodity_key = r.commodity_key
 AND w.price_type = 'wholesale'
WHERE r.price_type = 'retail';

-- Day-over-day change and 7-day average (fills in once there is history)
CREATE OR REPLACE VIEW gold.v_price_trends AS
SELECT
    full_date, commodity_key, commodity_name, variant, category, price_type,
    price_mid_per_unit,
    price_mid_per_unit - LAG(price_mid_per_unit) OVER w AS change_1d,
    ROUND(100.0 * (price_mid_per_unit - LAG(price_mid_per_unit) OVER w)
          / NULLIF(LAG(price_mid_per_unit) OVER w, 0), 2) AS change_1d_pct,
    ROUND(AVG(price_mid_per_unit) OVER (w ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS avg_7d
FROM gold.v_prices
WINDOW w AS (PARTITION BY commodity_key, price_type ORDER BY full_date);
