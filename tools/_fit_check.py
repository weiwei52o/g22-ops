# -*- coding: utf-8 -*-
"""评估：服务端 6 张表能否原地塞进客户端 pack 的既有槽位"""
import sys, os, struct, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN = 544
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
SRV = r"D:\g22\_newshop\server\GameServer64_ch1\data\db"

targets = [r"db\pet\petracedesc.xml", r"db\pet\petskilltable.xml",
           r"db\pet\petgenerationtable.xml", r"db\collectingform.xml",
           r"db\ItemMetalAblilitytable.xml", r"db\CompensationTable.xml"]

f = open(pack, "rb")
hdr = f.read(HEADER_LEN)
sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from("<4siiiqQ", hdr, 0)
count, list_len, blank, data_len = struct.unpack_from("<iiIi", hdr, 512)
lb = f.read(list_len)
p = 0
entries = []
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
    entries.append((nm, seed, off, csize, usize, flag))
f.close()

offs = sorted([e[2] for e in entries if e[2] > 0])
print("fmt=%d  条目=%d  data_len=%d" % (fmt, count, data_len if data_len > 0 else data_len + (1 << 32)))
print("%-34s %8s %10s %10s %10s %8s" % ("条目", "现csize", "槽位容量", "新内容", "新压缩", "判定"))
for t in targets:
    e = [x for x in entries if x[0].lower() == t.lower()]
    if not e:
        print("%-34s 不在 pack" % t); continue
    nm, seed, off, csize, usize, flag = e[0]
    nxt = min([x for x in offs if x > off], default=(data_len if data_len > 0 else data_len + (1 << 32)))
    cap = nxt - off
    srv_path = os.path.join(SRV, t.replace("\\", os.sep)[3:])
    content = open(srv_path, "rb").read()
    blob = zlib.compress(content, 9)
    if fmt != 1:
        blob = pp.mt_crypt(blob, 12345)
    ok = "可塞" if len(blob) <= cap else "塞不进"
    print("%-34s %8d %10d %10d %10d %8s" % (t, csize, cap, len(content), len(blob), ok))
