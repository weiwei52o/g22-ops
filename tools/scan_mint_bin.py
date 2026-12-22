# -*- coding: utf-8 -*-
"""扫描全部 .mint（含二进制字节码），找 在线挂机/经验 相关字符串常量。"""
import os, sys, re

ROOT = r"D:\g22\_newshop\server\GameServer64_ch1\data\script"

# UTF-8 中文
KEYS = {
    "挂机": "挂机".encode("utf-8"),
    "在线": "在线".encode("utf-8"),
    "经验值": "经验值".encode("utf-8"),
    "参与": "参与".encode("utf-8"),
    "GainExp": b"GainExp",
    "SetConnectionMaintain": b"SetConnectionMaintain",
    "ActionEffect": b"ActionEffect",
}

def ctx(data, pos, span=60):
    s = data[max(0,pos-span): pos+span]
    return s.decode("utf-8", errors="ignore").replace("\r"," ").replace("\n"," ")

results = {k: [] for k in KEYS}

for dirpath, _, files in os.walk(ROOT):
    for fn in files:
        if not fn.lower().endswith(".mint"):
            continue
        p = os.path.join(dirpath, fn)
        try:
            data = open(p, "rb").read()
        except Exception:
            continue
        for name, key in KEYS.items():
            i = data.find(key)
            if i >= 0:
                results[name].append((p, i, ctx(data, i)))

for name in KEYS:
    lst = results[name]
    print("=" * 70)
    print("[%s] 命中 %d 个文件" % (name, len(lst)))
    for p, off, c in lst[:14]:
        print("   %s @%d\n      %s" % (p.replace(ROOT,""), off, c[:130]))
