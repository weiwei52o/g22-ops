# -*- coding: utf-8 -*-
"""对塞不进的 3 张表做瘦身（删注释、标签间空白）后再评估压缩大小"""
import sys, os, re, zlib, struct
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN = 544
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
SRV = r"D:\g22\_newshop\server\GameServer64_ch1\data\db"
OUT = r"D:\g22\_tools\_out"
os.makedirs(OUT, exist_ok=True)

targets = {
    r"db\pet\petskilltable.xml": "petskilltable",
    r"db\collectingform.xml": "collectingform",
    r"db\ItemMetalAblilitytable.xml": "ItemMetalAblilitytable",
}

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
DL = data_len if data_len > 0 else data_len + (1 << 32)

for t, short in targets.items():
    e = [x for x in entries if x[0].lower() == t.lower()][0]
    nm, seed, off, csize, usize, flag = e
    cap = min([x for x in offs if x > off], default=DL) - off
    srv_path = os.path.join(SRV, t.replace("\\", os.sep)[3:])
    raw = open(srv_path, "rb").read()
    t0 = raw.decode("utf-16")
    # 1) 删 XML 注释
    t1 = re.sub(r'<!--.*?-->', '', t0, flags=re.S)
    # 2) 标签之间空白折叠
    t2 = re.sub(r'>\s+<', '><', t1)
    # 3) 行首行尾空白
    t3 = "\n".join(line.strip() for line in t2.splitlines() if line.strip())
    out = t3.encode("utf-16")
    blob = zlib.compress(out, 9)
    if fmt != 1:
        blob = pp.mt_crypt(blob, 12345)
    print("%-32s 槽位=%7d  原压缩=%7d  瘦身内容=%8d  瘦身压缩=%7d  %s" %
          (t, cap, len(zlib.compress(raw, 9)), len(out), len(blob), "可塞" if len(blob) <= cap else "仍差 %d" % (len(blob) - cap)))
    if len(blob) <= cap:
        open(os.path.join(OUT, "slim_" + short + ".xml"), "wb").write(out)
        print("       -> 已写出 slim_%s.xml" % short)
