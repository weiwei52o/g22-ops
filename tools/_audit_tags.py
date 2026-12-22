# -*- coding: utf-8 -*-
"""抽验：服务端比客户端大的几张表，差在多少条目"""
import sys, struct, zlib, os, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN = 544
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
SRV = r"D:\g22\_newshop\server\GameServer64_ch1\data\db"

targets = [r"db\collectingform.xml", r"db\pet\petskilltable.xml",
           r"db\ItemMetalAblilitytable.xml", r"db\pet\petracedesc.xml",
           r"db\CompensationTable.xml", r"db\pet\petgenerationtable.xml"]

f = open(pack, "rb")
hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from("<iiIi", hdr, 512)
lb = f.read(list_len)
p = 0
cli = {}
for _ in range(count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1); name = lb[p:p+size-1]; p += size - 1
    elif nt == 4:
        name = lb[p:p+0x5F]; p += 0x5F
    elif nt == 5:
        size = struct.unpack_from("<I", lb, p)[0]; p += 4; name = lb[p:p+size]; p += size
    else:
        break
    seed, zero, off, csize, usize, flag = struct.unpack_from("<IIIIII", lb, p)
    p += 64
    nm = name.split(b"\0")[0].decode("utf-8", "replace")
    if nm in targets:
        f.seek(HEADER_LEN + list_len + off)
        raw = f.read(csize)
        try:
            d = zlib.decompress(pp.mt_crypt(raw, seed)) if flag else raw
        except Exception:
            d = zlib.decompress(raw)
        cli[nm] = d.decode("utf-16", "replace")
f.close()

def count_tags(t):
    # 统计最常见的顶层标签数
    tags = re.findall(r'<([A-Za-z_][\w]*)', t)
    from collections import Counter
    c = Counter(tags)
    return c.most_common(4)

for t in targets:
    srv_path = os.path.join(SRV, t.replace("\\", os.sep)[3:])
    print("=" * 70)
    print(t)
    if t in cli:
        print("  客户端 %d 字符  标签TOP: %s" % (len(cli[t]), count_tags(cli[t])))
    else:
        print("  客户端 未找到")
    if os.path.exists(srv_path):
        st = open(srv_path, "rb").read().decode("utf-16", "replace")
        print("  服务端 %d 字符  标签TOP: %s" % (len(st), count_tags(st)))
    else:
        print("  服务端 缺失", srv_path)
