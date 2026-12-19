CREATE SCHEMA IF NOT EXISTS silver;

DROP TABLE IF EXISTS silver.commodity_map;
CREATE TABLE silver.commodity_map (
    item_raw      text PRIMARY KEY,
    commodity_key text NOT NULL UNIQUE,
    item_en       text NOT NULL,
    category      text NOT NULL,
    variant       text,
    unit          text NOT NULL,
    unit_qty      integer NOT NULL DEFAULT 1
);

\copy silver.commodity_map FROM 'seed/commodity_map.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
