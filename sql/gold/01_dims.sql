CREATE SCHEMA IF NOT EXISTS gold;

DROP TABLE IF EXISTS gold.dim_date CASCADE;
CREATE TABLE gold.dim_date AS
SELECT
    TO_CHAR(d, 'YYYYMMDD')::int       AS date_key,
    d::date                           AS full_date,
    EXTRACT(YEAR FROM d)::int         AS year,
    EXTRACT(QUARTER FROM d)::int      AS quarter,
    EXTRACT(MONTH FROM d)::int        AS month,
    TRIM(TO_CHAR(d, 'Month'))         AS month_name,
    EXTRACT(DAY FROM d)::int          AS day,
    TRIM(TO_CHAR(d, 'Day'))           AS day_name,
    EXTRACT(ISODOW FROM d) IN (5, 6)  AS is_weekend
FROM generate_series('2020-01-01'::date, '2030-12-31'::date, '1 day') AS d;
ALTER TABLE gold.dim_date ADD PRIMARY KEY (date_key);

DROP TABLE IF EXISTS gold.dim_commodity CASCADE;
CREATE TABLE gold.dim_commodity AS
SELECT
    ROW_NUMBER() OVER (ORDER BY category, item_en, commodity_key)::int AS commodity_id,
    commodity_key,
    item_en   AS commodity_name,
    category,
    variant,
    unit,
    unit_qty
FROM silver.commodity_map;
ALTER TABLE gold.dim_commodity ADD PRIMARY KEY (commodity_id);
ALTER TABLE gold.dim_commodity ADD UNIQUE (commodity_key);
