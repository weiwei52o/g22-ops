# -*- coding: utf-8 -*-
"""全量扫 .mint（UTF-16 为主）：找 GainExp(5000...) 与 SetConnectionMaintain(1, ...)。"""
import os, re

ROOT = r"D:\g22\_newshop\server\GameServer64_ch1\data\script"

RE_GAIN5000 = re.compile(r"GainExp\s*\(\s*5000", re.I)
RE_CONN1 = re.compile(r"SetConnectionMaintain\s*\(\s*(\d+)")
RE_GAIN = re.compile(r"GainExp\s*\(\s*([0-9]+)")

def load_text(p):
    data = open(p, "rb").read()
    # 先试 utf-16-le
    try:
        t = data.decode("utf-16-le", errors="ignore")
    except Exception:
        return ""
    return t

rows = []
conn1 = []
gain5000 = []
allgain = []

for dirpath, _, files in os.walk(ROOT):
    for fn in files:
        if not fn.lower().endswith(".mint"):
            continue
        p = os.path.join(dirpath, fn)
        rel = p.replace(ROOT, "")
        try:
            t = load_text(p)
        except Exception:
            continue
        if "GainExp" not in t and "SetConnectionMaintain" not in t:
            continue
        for m in RE_CONN1.finditer(t):
            conn1.append((rel, int(m.group(1))))
        for m in RE_GAIN5000.finditer(t):
            seg = t[max(0,m.start()-200): m.start()+200].replace("\r"," ").replace("\n"," ")
            gain5000.append((rel, seg))
        for m in RE_GAIN.finditer(t):
            allgain.append((rel, int(m.group(1))))

print("=== SetConnectionMaintain 定时器分布 ===")
from collections import Counter
c = Counter(x[1] for x in conn1)
for k,v in sorted(c.items()):
    print("   %4d 分钟 : %d 处" % (k, v))
print("   setTimer=1 的文件:")
for rel, v in conn1:
    if v == 1:
        print("      ", rel)

print("\n=== GainExp(5000...) 命中 %d ===" % len(gain5000))
for rel, seg in gain5000[:20]:
    print("   ", rel)
    print("       ", seg[:180])

print("\n=== 所有 GainExp 数值 ===")
c2 = Counter(x[1] for x in allgain)
for k,v in sorted(c2.items(), key=lambda z:-z[1])[:25]:
    print("   %10d : %d 次" % (k, v))
print("   出现 5000 的文件:", sorted(set(r for r,n in allgain if n==5000)))
