CREATE TABLE IF NOT EXISTS bronze.inflation_raw (
    id             BIGSERIAL PRIMARY KEY,
    run_id         INT NOT NULL REFERENCES bronze.ingestion_logs(run_id),
    source_name    TEXT NOT NULL,
    dataset_code   TEXT NOT NULL,
    source_url     TEXT,
    source_key     TEXT,
    raw_record     JSONB NOT NULL,
    ingested_at    TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS bronze.exchange_rates_raw (
    LIKE bronze.inflation_raw INCLUDING DEFAULTS
);
ALTER TABLE bronze.exchange_rates_raw ADD PRIMARY KEY (id);
ALTER TABLE bronze.exchange_rates_raw
    ADD FOREIGN KEY (run_id) REFERENCES bronze.ingestion_logs(run_id);
CREATE SEQUENCE IF NOT EXISTS bronze.exchange_rates_raw_id_seq OWNED BY bronze.exchange_rates_raw.id;
ALTER TABLE bronze.exchange_rates_raw
    ALTER COLUMN id SET DEFAULT nextval('bronze.exchange_rates_raw_id_seq');
