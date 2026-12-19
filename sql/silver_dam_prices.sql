CREATE TABLE IF NOT EXISTS silver.dam_prices (
    report_date        date          NOT NULL,
    price_type         text          NOT NULL CHECK (price_type IN ('retail','wholesale')),
    commodity_key      text          NOT NULL,
    item_en            text          NOT NULL,
    category           text          NOT NULL,
    variant            text,
    unit               text          NOT NULL,
    unit_qty           integer       NOT NULL,
    price_min          numeric(12,2) NOT NULL,
    price_max          numeric(12,2) NOT NULL,
    price_mid          numeric(12,2) NOT NULL,
    price_min_per_unit numeric(12,2) NOT NULL,
    price_max_per_unit numeric(12,2) NOT NULL,
    price_mid_per_unit numeric(12,2) NOT NULL,
    change_pct         numeric(7,2),
    direction          text,
    source_run_id      integer       NOT NULL,
    source_key         text          NOT NULL,
    loaded_at          timestamp     NOT NULL DEFAULT now(),
    PRIMARY KEY (report_date, price_type, commodity_key)
);

-- Rebuild from Bronze (safe to re-run any time)
TRUNCATE silver.dam_prices;

INSERT INTO silver.dam_prices (
    report_date, price_type, commodity_key, item_en, category, variant, unit, unit_qty,
    price_min, price_max, price_mid,
    price_min_per_unit, price_max_per_unit, price_mid_per_unit,
    change_pct, direction, source_run_id, source_key)
SELECT
    d.report_date, d.price_type, m.commodity_key, m.item_en, m.category, m.variant, m.unit, m.unit_qty,
    d.price_min, d.price_max, round((d.price_min + d.price_max) / 2, 2),
    round(d.price_min / m.unit_qty, 2), round(d.price_max / m.unit_qty, 2),
    round(((d.price_min + d.price_max) / 2) / m.unit_qty, 2),
    d.change_pct, d.direction, d.run_id, d.source_key
FROM (
    SELECT DISTINCT ON ((raw_record->>'report_date'), (raw_record->>'price_type'),
                        silver.norm_text(raw_record->>'item_raw'))
        run_id,
        source_key,
        (raw_record->>'report_date')::date          AS report_date,
        raw_record->>'price_type'                   AS price_type,
        silver.norm_text(raw_record->>'item_raw')   AS item_norm,
        (raw_record->>'price_min')::numeric         AS price_min,
        (raw_record->>'price_max')::numeric         AS price_max,
        (raw_record->>'change_pct')::numeric        AS change_pct,
        raw_record->>'direction'                    AS direction
    FROM bronze.dam_prices_raw
    ORDER BY (raw_record->>'report_date'), (raw_record->>'price_type'),
             silver.norm_text(raw_record->>'item_raw'), run_id DESC, id DESC
) d
JOIN silver.commodity_map m ON m.item_norm = d.item_norm;
