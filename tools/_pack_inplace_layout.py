#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把改好的布局以「原地覆盖」方式写回 470_SQ.pack（正确压缩+异或加密），并把之前误追加的尾部字节截掉。"""
import sys, struct, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp

PACK = r"D:\MabinogiPotato\package\470_SQ.pack"
NEW = r"D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml"
TARGET = r"db\layout2\newcharacter\renewal\newcharacter2renewal.xml"
ORIG_LEN = 427013008          # 改动前的文件长度（去掉两次误追加的 21432 字节）
SEED = 1234567

content = open(NEW, "rb").read()
blob = pp.mt_crypt(zlib.compress(content, 9), SEED)
print("新内容 %d 字节，压缩+加密后 %d 字节" % (len(content), len(blob)))

f = open(PACK, "rb")
hdr = f.read(544)
f.seek(544)
count, list_len = struct.unpack_from("<ii", hdr, 512)
lb = f.read(list_len)
data_start = 544 + list_len
data = f.read()
f.close()
print("条目数=%d 列表=%d 数据区=%d" % (count, list_len, len(data)))

p = 0
hit = None
for idx in range(count):
    start = p
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1)
        name = lb[p:p + size - 1]; p += size - 1
    elif nt == 4:
        name = lb[p:p + 0x5F]; p += 0x5F
    elif nt == 5:
        n = struct.unpack_from("<I", lb, p)[0]; p += 4
        name = lb[p:p + n]; p += n
    else:
        raise ValueError("bad nt %d at %d" % (nt, start))
    if len(name) == 0:
        name = b""
    key = name.split(b"\0")[0].decode("ascii", "replace").lower()
    rec_off = p
    seed, zero, off, csize, usize, flag = struct.unpack_from("<IIIIII", lb, p)
    p += 64
    if key == TARGET.lower() and hit is None:
        hit = dict(rec=rec_off, off=off, csize=csize, usize=usize, seed=seed, flag=flag)

if hit is None:
    raise SystemExit("没找到条目")

print("原条目: seed=%d off=%d csize=%d usize=%d flag=%d" % (hit["seed"], hit["off"], hit["csize"], hit["usize"], hit["flag"]))
if len(blob) > hit["csize"]:
    raise SystemExit("压缩后 %d > 原槽位 %d，塞不进去" % (len(blob), hit["csize"]))

# 原地覆盖数据
newdata = bytearray(data)
newdata[hit["off"]:hit["off"] + hit["csize"]] = bytes(blob) + b"\0" * (hit["csize"] - len(blob))
newdata = newdata[:ORIG_LEN - data_start]          # 截掉误追加的尾部

# 改记录头
newlb = bytearray(lb)
struct.pack_into("<IIIIII", newlb, hit["rec"], SEED, 0, hit["off"], len(blob), len(content), 1)

# 改包头 data_len
newhdr = bytearray(hdr)
struct.pack_into("<i", newhdr, 524, len(newdata))

with open(PACK, "wb") as fh:
    fh.write(bytes(newhdr)); fh.write(bytes(newlb)); fh.write(bytes(newdata))
print("已写回，包新长度=%d" % (544 + len(newlb) + len(newdata)))

# 复核：重新读回来解密
f = open(PACK, "rb")
h = f.read(544); f.seek(544)
c2, l2 = struct.unpack_from("<ii", h, 512)
lb2 = f.read(l2); ds2 = 544 + l2; d2 = f.read(); f.close()
p = 0; got = None
for idx in range(c2):
    nt = lb2[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1); name = lb2[p:p + size - 1]; p += size - 1
    elif nt == 4:
        name = lb2[p:p + 0x5F]; p += 0x5F
    elif nt == 5:
        n = struct.unpack_from("<I", lb2, p)[0]; p += 4; name = lb2[p:p + n]; p += n
    seed, zero, off, csize, usize, flag = struct.unpack_from("<IIIIII", lb2, p); p += 64
    if name.split(b"\0")[0].decode("ascii", "replace").lower() == TARGET.lower():
        got = (seed, off, csize, usize, flag)
if got is None:
    raise SystemExit("复核失败：条目丢失")
seed, off, csize, usize, flag = got
raw = d2[off:off + csize]
plain = zlib.decompress(pp.mt_crypt(raw, seed))
print("复核: seed=%d off=%d csize=%d usize=%d flag=%d 解出=%d 一致=%s" %
      (seed, off, csize, usize, flag, len(plain), plain == content))
