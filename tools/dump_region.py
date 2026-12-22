# -*- coding: utf-8 -*-
import sys, os
p = r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
data = open(p,"rb").read()

def dump(off, back=0x60, fwd=0x2000, label=""):
    print("="*72)
    print("%s  @0x%x" % (label, off))
    s = data[off-back: off+fwd]
    # 把 UTF-16 串解出来
    txt = s.decode("utf-16-le", errors="ignore")
    # 只保留可打印
    chunks = []
    cur = []
    for ch in txt:
        if ch.isprintable() and ch not in "\x00":
            cur.append(ch)
        else:
            if len(cur) >= 4:
                chunks.append("".join(cur))
            cur = []
    if len(cur) >= 4: chunks.append("".join(cur))
    for c in chunks:
        print("   ", c[:150])

dump(0xee9570, back=0x400, fwd=0x600, label="SetConnectionMaintain 区域")
dump(0xe9e538, back=0x200, fwd=0x400, label="GainExp UTF16 区域")
dump(0xdfc4c4, back=0x100, fwd=0x300, label="playtime 区域")
