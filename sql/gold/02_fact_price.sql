DROP TABLE IF EXISTS gold.fact_price CASCADE;
CREATE TABLE gold.fact_price AS
SELECT
    TO_CHAR(p.report_date, 'YYYYMMDD')::int AS date_key,
    c.commodity_id,
    p.price_type,
    p.price_min,
    p.price_max,
    p.price_mid,
    p.price_min_per_unit,
    p.price_max_per_unit,
    p.price_mid_per_unit
FROM silver.dam_prices p
JOIN gold.dim_commodity c ON c.commodity_key = p.commodity_key;

ALTER TABLE gold.fact_price
    ADD PRIMARY KEY (date_key, commodity_id, price_type),
    ADD FOREIGN KEY (date_key) REFERENCES gold.dim_date(date_key),
    ADD FOREIGN KEY (commodity_id) REFERENCES gold.dim_commodity(commodity_id);

CREATE INDEX ix_fact_price_commodity ON gold.fact_price (commodity_id, date_key);
