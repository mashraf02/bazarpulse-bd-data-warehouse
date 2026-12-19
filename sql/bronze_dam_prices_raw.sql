CREATE TABLE IF NOT EXISTS bronze.dam_prices_raw (
    id           bigserial PRIMARY KEY,
    run_id       integer   NOT NULL REFERENCES bronze.ingestion_logs(run_id),
    source_name  text      NOT NULL,
    dataset_code text      NOT NULL,
    source_url   text,
    source_key   text,
    raw_record   jsonb     NOT NULL,
    ingested_at  timestamp NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_dam_prices_raw_source_key ON bronze.dam_prices_raw (source_key);
CREATE INDEX IF NOT EXISTS idx_dam_prices_raw_run_id ON bronze.dam_prices_raw (run_id);
