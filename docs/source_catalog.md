# Source Catalog (Phase 1 findings)

| Source | Status | Format | Grain | Coverage | Notes |
|---|---|---|---|---|---|
| World Bank Open Data (BGD) | VERIFIED | JSON API, no key | Annual | Inflation 1987-2025, CPI 1986-2025, FX (BDT/USD) 1971-2025 | Slow at times; needs retry + long timeout. Null values exist for some years. |
| NASA POWER | VERIFIED | JSON API, no key | Daily, per lat/lon point | Tested Jan 2025 (T2M, PRECTOTCORR) | -999 means missing. Needs a coordinate per location. |
| FAOSTAT | TO VERIFY | Bulk CSV / API | Annual | ? | Check licence and Bangladesh production data |
| DAM (daily prices) | TO VERIFY | ? | ? | ? | Most important source. Record format, history, terms of use. |
| Bangladesh Bank (FX, indicators) | TO VERIFY | ? | ? | ? | Possibly Excel/PDF publications |
| BBS (CPI) | TO VERIFY | ? | ? | ? | Possibly PDF publications |

## Probe log
- Retrieved via `ingestion/probe_sources.py`. The first World Bank call timed out (30s); succeeded with retries and a 120s read timeout.
