import json
from datetime import datetime
from pathlib import Path
from sqlalchemy import text
from db import get_engine
from http_client import SESSION, TIMEOUT
from dam_home_parser import parse_homepage, validate

SOURCE = "DAM Homepage (Dhaka daily prices)"
URL = "https://dam.gov.bd/"
RAW_DIR = Path(__file__).resolve().parent.parent / "data" / "raw" / "dam"

DATASET = {"retail": "dam_home_dhaka_retail", "wholesale": "dam_home_dhaka_wholesale"}

INSERT_SQL = text(
    "INSERT INTO bronze.dam_prices_raw "
    "(run_id, source_name, dataset_code, source_url, source_key, raw_record) "
    "VALUES (:run_id, :source_name, :dataset_code, :source_url, :source_key, CAST(:raw_record AS jsonb))"
)


def main():
    engine = get_engine()
    with engine.begin() as conn:
        run_id = conn.execute(
            text("INSERT INTO bronze.ingestion_logs (source_name, status) "
                 "VALUES (:s, 'running') RETURNING run_id"), {"s": SOURCE}
        ).scalar()
    print(f"Started run {run_id}")

    extracted = loaded = 0
    status, err = "success", None
    try:
        r = SESSION.get(URL, timeout=TIMEOUT)
        r.raise_for_status()
        r.encoding = "utf-8"
        html = r.text

        # Keep the raw page so we can re-parse later if the parser changes
        RAW_DIR.mkdir(parents=True, exist_ok=True)
        fetched_at = datetime.now()
        snap = RAW_DIR / f"homepage_{fetched_at:%Y%m%d_%H%M%S}.html"
        snap.write_text(html, encoding="utf-8")

        rows = parse_homepage(html)
        extracted = len(rows)
        validate(rows)  # raises if the page layout looks wrong

        records = [{
            "run_id": run_id,
            "source_name": SOURCE,
            "dataset_code": DATASET[row["price_type"]],
            "source_url": URL,
            "source_key": f'{row["report_date"]}|{row["price_type"]}|{row["item_raw"]}',
            "raw_record": json.dumps(
                {**row, "snapshot_file": snap.name, "fetched_at": fetched_at.isoformat()},
                ensure_ascii=False),
        } for row in rows]

        with engine.begin() as conn:
            conn.execute(INSERT_SQL, records)
        loaded = len(records)
        print(f"Loaded {loaded} rows (report date {rows[0]['report_date']})")
    except Exception as e:
        status, err = "failed", str(e)[:500]
        print("FAILED:", err)

    with engine.begin() as conn:
        conn.execute(text(
            "UPDATE bronze.ingestion_logs SET ended_at = now(), status = :st, "
            "rows_extracted = :ex, rows_loaded = :lo, rows_rejected = :rj, error_message = :err "
            "WHERE run_id = :id"),
            {"st": status, "ex": extracted, "lo": loaded, "rj": extracted - loaded, "err": err, "id": run_id})
    print(f"Run {run_id} finished: {status}")


if __name__ == "__main__":
    main()
