# -*- coding: utf-8 -*-
"""再扫 .mint：同时按 UTF-8 与 UTF-16LE 找关键词。"""
import os

ROOT = r"D:\g22\_newshop\server\GameServer64_ch1\data\script"

def variants(s):
    b = s.encode("utf-8")
    u = s.encode("utf-16-le")
    return [(b"utf8", b), (b"utf16", u)]

KEYS = ["挂机", "在线", "参与经验", "经验值", "SetConnectionMaintain", "GainExp"]

def ctx(data, pos, span=80, enc="utf-8"):
    s = data[max(0,pos-span): pos+span]
    try:
        return s.decode(enc, errors="ignore").replace("\r"," ").replace("\n"," ").replace("\x00","")
    except Exception:
        return ""

hits = {}
for dirpath, _, files in os.walk(ROOT):
    for fn in files:
        if not fn.lower().endswith(".mint"):
            continue
        p = os.path.join(dirpath, fn)
        try:
            data = open(p, "rb").read()
        except Exception:
            continue
        for name in KEYS:
            for enc, key in variants(name):
                i = data.find(key)
                if i >= 0:
                    hits.setdefault((name, enc), []).append(
                        (p.replace(ROOT,""), i, ctx(data, i, enc="utf-16-le" if enc=="utf16" else "utf-8")))

for (name, enc), lst in sorted(hits.items()):
    print("=" * 70)
    print("[%s/%s] %d 文件" % (name, enc, len(lst)))
    for p, off, c in lst[:20]:
        print("   %s @%d\n      %s" % (p, off, c[:120]))
