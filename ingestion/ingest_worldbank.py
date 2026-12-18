import json
from sqlalchemy import text
from db import get_engine
from http_client import SESSION, TIMEOUT

SOURCE = "World Bank Open Data"
INDICATORS = [
    ("FP.CPI.TOTL.ZG", "bronze.inflation_raw"),
    ("FP.CPI.TOTL",    "bronze.inflation_raw"),
    ("PA.NUS.FCRF",    "bronze.exchange_rates_raw"),
]

def fetch_all_pages(indicator):
    url = f"https://api.worldbank.org/v2/country/BGD/indicator/{indicator}"
    page, rows = 1, []
    while True:
        r = SESSION.get(url, params={"format": "json", "per_page": 100, "page": page}, timeout=TIMEOUT)
        r.raise_for_status()
        meta, data = r.json()
        rows.extend(data)
        if page >= meta["pages"]:
            break
        page += 1
    return url, rows

def main():
    engine = get_engine()
    with engine.begin() as conn:
        run_id = conn.execute(
            text("INSERT INTO bronze.ingestion_logs (source_name, status) "
                 "VALUES (:s, 'running') RETURNING run_id"), {"s": SOURCE}
        ).scalar()
    print(f"Started run {run_id}")

    extracted = loaded = 0
    try:
        for indicator, table in INDICATORS:
            url, rows = fetch_all_pages(indicator)
            extracted += len(rows)
            records = [{
                "run_id": run_id, "src": SOURCE, "code": indicator, "url": url,
                "key": f"BGD|{indicator}|{row['date']}",
                "raw": json.dumps(row),
            } for row in rows]
            with engine.begin() as conn:
                conn.execute(text(
                    f"INSERT INTO {table} (run_id, source_name, dataset_code, source_url, source_key, raw_record) "
                    "VALUES (:run_id, :src, :code, :url, :key, CAST(:raw AS JSONB))"), records)
            loaded += len(records)
            print(f"  {indicator}: loaded {len(records)} rows into {table}")
        status, err = "success", None
    except Exception as e:
        status, err = "failed", str(e)[:500]
        print("FAILED:", err)

    with engine.begin() as conn:
        conn.execute(text(
            "UPDATE bronze.ingestion_logs SET ended_at = now(), status = :st, "
            "rows_extracted = :ex, rows_loaded = :lo, rows_rejected = 0, error_message = :err "
            "WHERE run_id = :id"),
            {"st": status, "ex": extracted, "lo": loaded, "err": err, "id": run_id})
    print(f"Run {run_id} finished: {status}")

if __name__ == "__main__":
    main()
