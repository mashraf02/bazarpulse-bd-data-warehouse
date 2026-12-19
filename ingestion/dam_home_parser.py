import re, sys
from datetime import datetime
from bs4 import BeautifulSoup

BN = str.maketrans("০১২৩৪৫৬৭৮৯", "0123456789")
NUM = r"[০-৯\d.]+"

SEC_RE = re.compile(
    r"ঢাকা মহানগরীর আজকের \((\S+?)\) তারিখের বাজারদর \((খুচরা|পাইকারি)\):(.*?)"
    r"(?=ঢাকা মহানগরীর আজকের|নোটিশ বোর্ড|$)")
# No "start" anchor: the name is everything that is not | % or :
ITEM_RE = re.compile(
    rf"([^|%:]+?)\s*:\s*({NUM})\s*-\s*({NUM})\s*([≃▲▼])\s*(-?{NUM})?\s*%")

KIND = {"খুচরা": "retail", "পাইকারি": "wholesale"}
DIRECTION = {"≃": "flat", "▲": "up", "▼": "down"}


def _f(s):
    return float(s.translate(BN)) if s else None


def parse_homepage(html):
    text = BeautifulSoup(html, "html.parser").get_text(" ")
    text = re.sub(r"\s+", " ", text)
    rows = []
    for m in SEC_RE.finditer(text):
        report_date = datetime.strptime(m.group(1).translate(BN), "%d-%m-%Y").date()
        price_type = KIND[m.group(2)]
        for im in ITEM_RE.finditer(m.group(3)):
            rows.append({
                "report_date": report_date.isoformat(),
                "price_type": price_type,
                "item_raw": im.group(1).strip(),
                "price_min": _f(im.group(2)),
                "price_max": _f(im.group(3)),
                "direction": DIRECTION[im.group(4)],
                "change_pct": _f(im.group(5)),
            })
    return rows


def validate(rows):
    """Raise if the page layout looks different from what we expect."""
    by = {}
    for r in rows:
        by.setdefault(r["price_type"], []).append(r["item_raw"])
    if set(by) != {"retail", "wholesale"}:
        raise ValueError(f"Expected retail+wholesale sections, got {sorted(by)}")
    if set(by["retail"]) != set(by["wholesale"]):
        raise ValueError("Retail and wholesale item lists differ")
    if len(by["retail"]) < 25:
        raise ValueError(f"Too few items: {len(by['retail'])}")


if __name__ == "__main__":
    rows = parse_homepage(open(sys.argv[1], encoding="utf-8").read())
    for t in ("retail", "wholesale"):
        print(t, sum(1 for r in rows if r["price_type"] == t))
    validate(rows)
    print("validate OK")
    print(rows[0])
    print(rows[-1])
