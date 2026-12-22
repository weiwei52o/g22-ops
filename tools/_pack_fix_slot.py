#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把布局写回原始槽位（off=46350862），并修正条目头。"""
import sys, struct, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp

PACK = r"D:\MabinogiPotato\package\470_SQ.pack"
NEW = r"D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml"
TARGET = r"db\layout2\newcharacter\renewal\newcharacter2renewal.xml"
SLOT_OFF = 46350862          # 原始条目数据起点
SLOT_SIZE = 2539             # 原始槽位容量
SEED = 1234567

content = open(NEW, "rb").read()
blob = pp.mt_crypt(zlib.compress(content, 9), SEED)
print("内容 %d ；压缩+加密 %d ；槽位 %d" % (len(content), len(blob), SLOT_SIZE))
if len(blob) > SLOT_SIZE:
    raise SystemExit("塞不进去")

f = open(PACK, "rb")
hdr = f.read(544)
f.seek(544)
count, list_len = struct.unpack_from("<ii", hdr, 512)
lb = f.read(list_len)
data_start = 544 + list_len
data = bytearray(f.read())
f.close()
print("包长=%d 数据区=%d" % (544 + list_len + len(data), len(data)))
if SLOT_OFF + SLOT_SIZE > len(data):
    raise SystemExit("槽位越界")

# 写数据
data[SLOT_OFF:SLOT_OFF + SLOT_SIZE] = bytes(blob) + b"\0" * (SLOT_SIZE - len(blob))

# 定位记录头
p = 0; rec = None
for idx in range(count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1); name = lb[p:p + size - 1]; p += size - 1
    elif nt == 4:
        name = lb[p:p + 0x5F]; p += 0x5F
    elif nt == 5:
        n = struct.unpack_from("<I", lb, p)[0]; p += 4; name = lb[p:p + n]; p += n
    if name.split(b"\0")[0].decode("ascii", "replace").lower() == TARGET.lower():
        rec = p
    p += 64
if rec is None:
    raise SystemExit("找不到记录")

newlb = bytearray(lb)
struct.pack_into("<IIIIII", newlb, rec, SEED, 0, SLOT_OFF, len(blob), len(content), 1)

newhdr = bytearray(hdr)
struct.pack_into("<i", newhdr, 524, len(data))

with open(PACK, "wb") as fh:
    fh.write(bytes(newhdr)); fh.write(bytes(newlb)); fh.write(bytes(data))
print("写回完成，包长=%d" % (544 + len(newlb) + len(data)))

# 复核
f = open(PACK, "rb")
h = f.read(544); f.seek(544)
c2, l2 = struct.unpack_from("<ii", h, 512)
lb2 = f.read(l2); d2 = f.read(); f.close()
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
seed, off, csize, usize, flag = got
plain = zlib.decompress(pp.mt_crypt(d2[off:off + csize], seed))
print("复核 seed=%d off=%d csize=%d usize=%d flag=%d 解出=%d 与源文件一致=%s" %
      (seed, off, csize, usize, flag, len(plain), plain == content))
