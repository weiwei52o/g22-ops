# -*- coding: utf-8 -*-
"""全 XML 搜 gainexp 5000（mint 用 GainExp()，XML 任务/签到用 gainexp(...)）。"""
import os, re

ROOT = r"D:\g22\_newshop\server\GameServer64_ch1\data"

PATS = [
    re.compile(r"gainexp\s*\(\s*\d+\s*,\s*5000\s*\)", re.I),
    re.compile(r"gainexp[^)\r\n]*5000", re.I),
    re.compile(r"GainExp[^)\r\n]*5000", re.I),
]

hits = []
for dirpath, _, files in os.walk(ROOT):
    for fn in files:
        if not fn.lower().endswith((".xml", ".txt", ".data")):
            continue
        p = os.path.join(dirpath, fn)
        try:
            b = open(p, "rb").read()
        except Exception:
            continue
        for enc in ("utf-16-le", "utf-8", "gb18030"):
            try:
                t = b.decode(enc)
            except Exception:
                continue
            m = None
            for pat in PATS:
                m = pat.search(t)
                if m:
                    break
            if m:
                seg = t[max(0, m.start()-180): m.start()+180].replace("\r", " ").replace("\n", " ")
                hits.append((p.replace(ROOT, ""), enc, seg))
                break

print("命中 %d 个文件" % len(hits))
for rel, enc, seg in hits[:40]:
    print("=" * 70)
    print(rel, "(%s)" % enc)
    print("   ", seg[:320])
