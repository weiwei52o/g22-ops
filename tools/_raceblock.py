# -*- coding: utf-8 -*-
import sys, re, io

path = r"D:\g22\server_yd\server\GameServer64_ch1\data\db\Race.xml"
ids = sys.argv[1:] or ["730206", "730204"]

raw = open(path, "rb").read()
txt = None
for enc in ("utf-8-sig", "utf-16", "utf-16-le", "utf-8"):
    try:
        txt = raw.decode(enc)
        break
    except Exception:
        continue
if txt is None:
    txt = raw.decode("utf-8", "ignore")

for rid in ids:
    m = re.search(r'<Race\s+ID="%s"[^>]*>' % rid, txt)
    if not m:
        print("=== %s NOT FOUND ===" % rid)
        continue
    start = m.start()
    # find matching closing tag
    end = txt.find("</Race>", start)
    block = txt[start:end + 8]
    print("=" * 20, rid, "len=", len(block))
    print(block)
    print()
