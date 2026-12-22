# -*- coding: utf-8 -*-
"""审计：客户端 470_SQ.pack 内 db\* 与服务端 data\db\* 的大小差异"""
import sys, os, struct
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp

HEADER_LEN = 544
pack = r"D:\MabinogiPotato\package\470_SQ.pack"
SRV = r"D:\g22\_newshop\server\GameServer64_ch1\data\db"
OUT = r"D:\g22\_tools\_audit_db_diff.txt"

# ---- 客户端 pack 索引 ----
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
    nm = name.split(b"\0")[0].decode("utf-8", "replace").replace("\\", "/")
    low = nm.lower()
    if low.startswith("db/"):
        cli[low[3:]] = (nm, usize, csize)
f.close()

# ---- 服务端 data\db ----
srv = {}
for root, dirs, files in os.walk(SRV):
    for fn in files:
        fp = os.path.join(root, fn)
        rel = os.path.relpath(fp, SRV).replace("\\", "/").lower()
        try:
            srv[rel] = (os.path.relpath(fp, SRV).replace("\\", "/"), os.path.getsize(fp))
        except OSError:
            pass

lines = []
lines.append("客户端 pack db/* 条目数 = %d" % len(cli))
lines.append("服务端 data/db 文件数 = %d" % len(srv))
lines.append("")

both = sorted(set(cli) & set(srv))
diff = []
same = 0
for k in both:
    cn, cu, cc = cli[k]
    sn, ss = srv[k]
    if cu != ss:
        diff.append((k, cn, cu, ss))
    else:
        same += 1

lines.append("== 两边都有且大小一致: %d 个 ==" % same)
lines.append("")
lines.append("== 两边都有但大小不同: %d 个（按差异倍数排序） ==" % len(diff))
diff.sort(key=lambda x: -abs(x[2] - x[3]))
for k, cn, cu, ss in diff:
    ratio = (cu / ss) if ss else 0
    lines.append("  %-58s 客户端 %8d  服务端 %8d  比 %6.2f  (%+d)" % (cn, cu, ss, ratio, cu - ss))

only_cli = sorted(set(cli) - set(srv))
only_srv = sorted(set(srv) - set(cli))
lines.append("")
lines.append("== 只在客户端 pack 里（服务端没有）: %d 个 ==" % len(only_cli))
for k in only_cli:
    cn, cu, cc = cli[k]
    lines.append("  %-58s %8d" % (cn, cu))
lines.append("")
lines.append("== 只在服务端（pack 里没有）: %d 个 ==" % len(only_srv))
for k in only_srv:
    sn, ss = srv[k]
    lines.append("  %-58s %8d" % (sn, ss))

open(OUT, "w", encoding="utf-8").write("\n".join(lines))
print("\n".join(lines[:60]))
print("...")
print("完整报告 ->", OUT)
