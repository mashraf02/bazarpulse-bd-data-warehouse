CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;

CREATE TABLE IF NOT EXISTS bronze.ingestion_logs (
    run_id          SERIAL PRIMARY KEY,
    source_name     TEXT NOT NULL,
    started_at      TIMESTAMP NOT NULL DEFAULT now(),
    ended_at        TIMESTAMP,
    status          TEXT,
    rows_extracted  INT,
    rows_loaded     INT,
    rows_rejected   INT,
    error_message   TEXT
);
