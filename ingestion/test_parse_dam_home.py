import re, sys
from bs4 import BeautifulSoup

BN = str.maketrans("০১২৩৪৫৬৭৮৯", "0123456789")

def num(s):
    return float(s.translate(BN)) if s else None

html = open(sys.argv[1], encoding="utf-8").read()
text = BeautifulSoup(html, "html.parser").get_text(" ")
text = re.sub(r"\s+", " ", text)

sec_re = re.compile(
    r"ঢাকা মহানগরীর আজকের \((\d{2}-\d{2}-\d{4}|[০-৯]{2}-[০-৯]{2}-[০-৯]{4})\) "
    r"তারিখের বাজারদর \((খুচরা|পাইকারি)\):(.*?)(?=ঢাকা মহানগরীর আজকের|নোটিশ বোর্ড|$)")
item_re = re.compile(
    r"(?:^|\||%)\s*(.+?)\s*:\s*([০-৯\d.]+)\s*-\s*([০-৯\d.]+)"
    r"\s*[≃▲▼]\s*(-?[০-৯\d.]+)?\s*%")

total = 0
for m in sec_re.finditer(text):
    date, kind, body = m.group(1).translate(BN), m.group(2), m.group(3)
    items = item_re.findall(body)
    total += len(items)
    print(f"{date} {kind}: {len(items)} items")
    for name, lo, hi, chg in items[:3]:
        print("   ", name.strip(), num(lo), num(hi), num(chg))
print("TOTAL", total)
