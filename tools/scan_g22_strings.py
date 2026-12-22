# -*- coding: utf-8 -*-
"""扫描 G22 服务端二进制里的关键字符串，定位 在线挂机/经验 机制。"""
import re, sys, struct, os

TARGETS = [
    r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll",
    r"D:\g22\_newshop\server\GameServer64_ch1\ServiceHack.dll",
]

KW = [
    b"GainExp", b"gainexp", b"ActionEffect", b"actioneffect",
    b"SetConnectionMaintain", b"ConnectionMaintain",
    b"OnTime", b"ontime", b"PlayTime", b"playtime",
    b"OnlineReward", b"online_reward", b"LogInReward",
    b"plw_", b"plw_action",
]

ASCII_RE = re.compile(rb"[ -~]{6,200}")

def scan(path):
    with open(path, "rb") as f:
        data = f.read()
    print("=" * 70)
    print(os.path.basename(path), len(data), "bytes")
    hits = {}
    for m in ASCII_RE.finditer(data):
        s = m.group()
        for k in KW:
            if k in s:
                hits.setdefault(k.decode(), []).append((m.start(), s[:160]))
                break
    for k, v in sorted(hits.items()):
        print("  [%s] %d hits" % (k, len(v)))
        for off, s in v[:6]:
            print("     %08x  %r" % (off, s))
    # UTF-16LE
    print("  --- UTF16LE ---")
    hits2 = {}
    for k in KW:
        # 转 utf-16
        ku = k.decode().encode("utf-16-le")
        idx = 0
        cnt = 0
        first = []
        while True:
            i = data.find(ku, idx)
            if i < 0: break
            cnt += 1
            if cnt <= 4:
                first.append(i)
            idx = i + 1
        if cnt:
            hits2[k.decode()] = (cnt, first)
    for k, (c, f) in sorted(hits2.items()):
        print("     [%s] %d hits @ %s" % (k, c, [hex(x) for x in f]))

for p in TARGETS:
    if os.path.exists(p):
        scan(p)
    else:
        print("missing", p)
