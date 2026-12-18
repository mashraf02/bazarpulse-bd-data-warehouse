import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

def make_session():
    s = requests.Session()
    retry = Retry(
        total=4, connect=4, read=4,
        backoff_factor=3,                      # waits 3s, 6s, 12s, 24s
        status_forcelist=[429, 500, 502, 503, 504],
        allowed_methods=["GET"],
    )
    s.mount("https://", HTTPAdapter(max_retries=retry))
    return s

SESSION = make_session()
TIMEOUT = (15, 120)   # (connect, read) seconds

def probe_world_bank(indicator, label):
    url = f"https://api.worldbank.org/v2/country/BGD/indicator/{indicator}"
    r = SESSION.get(url, params={"format": "json", "per_page": 100}, timeout=TIMEOUT)
    r.raise_for_status()
    meta, rows = r.json()
    valid = [x for x in rows if x["value"] is not None]
    years = sorted(int(x["date"]) for x in valid)
    print(f"\n=== World Bank: {label} ({indicator}) ===")
    print(f"HTTP {r.status_code} | total rows: {meta['total']} | pages: {meta['pages']}")
    print(f"rows with a value: {len(valid)} | years {years[0]} to {years[-1]}")
    print("latest 3:", [(x["date"], x["value"]) for x in valid[:3]])

def probe_nasa_power():
    url = "https://power.larc.nasa.gov/api/temporal/daily/point"
    params = {
        "parameters": "T2M,PRECTOTCORR",
        "community": "AG",
        "latitude": 23.8103,
        "longitude": 90.4125,
        "start": "20250101",
        "end": "20250110",
        "format": "JSON",
    }
    r = SESSION.get(url, params=params, timeout=TIMEOUT)
    r.raise_for_status()
    data = r.json()["properties"]["parameter"]
    print("\n=== NASA POWER: daily weather, Dhaka ===")
    print(f"HTTP {r.status_code} | parameters: {list(data.keys())}")
    for day, temp in list(data["T2M"].items())[:3]:
        print(day, "temp C:", temp, "| rain mm:", data["PRECTOTCORR"][day])
    print("note: the value -999 means 'missing' in NASA POWER")

def attempt(name, func, *args):
    try:
        func(*args)
    except Exception as e:
        print(f"\n!!! {name} FAILED: {type(e).__name__}: {str(e)[:200]}")

if __name__ == "__main__":
    attempt("NASA POWER", probe_nasa_power)
    attempt("WB inflation", probe_world_bank, "FP.CPI.TOTL.ZG", "Inflation, consumer prices (annual %)")
    attempt("WB CPI", probe_world_bank, "FP.CPI.TOTL", "Consumer Price Index (2010 = 100)")
    attempt("WB exchange rate", probe_world_bank, "PA.NUS.FCRF", "Official exchange rate (BDT per USD)")
