# -*- coding: utf-8 -*-
import re, sys

path = r"D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml"
needle = sys.argv[1] if len(sys.argv) > 1 else "730206"

raw = open(path, "rb").read()
txt = None
for enc in ("utf-8-sig", "utf-16", "utf-16-le", "utf-8"):
    try:
        txt = raw.decode(enc); break
    except Exception:
        continue
if txt is None:
    txt = raw.decode("utf-8", "ignore")

lines = txt.splitlines()
hits = [(i, l) for i, l in enumerate(lines) if needle in l]
print("total hits:", len(hits))
for i, l in hits[:8]:
    print("-" * 30, "line", i + 1)
    print(l.strip()[:1200])
    # also print surrounding context for <Pet> blocks
    print("  ctx:", " | ".join(x.strip()[:120] for x in lines[max(0, i - 2):i]))
