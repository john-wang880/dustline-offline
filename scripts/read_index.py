"""Extract names + source addresses from the public compare lists, no asset data."""
import argparse
import csv
import json
from pathlib import Path
import re
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
URL = "https://news.4399.com/gonglue/ssjj/wuqi/"
PAGES = {"wq":713734,"fwq":713732,"jzwq":713737,"tzwq":708794}
SLOTS = dict(zip(PAGES,["主武器","副武器","近战武器","投掷武器"]))

def read(slot, last, cache=None):
    url = f"{URL}{slot}/{last}.html"
    if cache:
        s = (cache/f"{slot}.html").read_bytes()
    else:
        with urlopen(url,timeout=30) as r:
            s=r.read()
    page=s.decode("gb18030","replace")
    data=json.JSONDecoder().raw_decode(re.split(r"var\s+data_json\s*=\s*",page,1)[1])[0]
    for k,v in data.items():
        # Cutoff here is the last identified 2016 entry in *each* comparison list.
        # Check separate event records for retroactive additions and omissions.
        if not k.isdigit() or int(k)>last:
            continue
        assert v["url"].endswith(f"/{slot}/{k}.html")
        yield [k,v["shorttitle"].strip(),SLOTS[slot],f"{URL}{slot}/{k}.html"]

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--cache',type=Path)
    p.add_argument('--out',type=Path,default=ROOT/'catalog'/'index.csv')
    args=p.parse_args()
    rows=[r for slot,last in PAGES.items() for r in sorted(read(slot,last,args.cache))]
    assert len({r[0] for r in rows})==len(rows)
    with args.out.open("w",encoding="utf-8-sig",newline="") as file:
        w=csv.writer(file,lineterminator="\n")
        w.writerow(['图鉴编号','图鉴名称','栏位','出处'])
        w.writerows(rows)
    print(len(rows),args.out)
if __name__=="__main__":
    main()
