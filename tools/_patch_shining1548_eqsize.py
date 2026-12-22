# -*- coding: utf-8 -*-
"""1.5.48：等长原地补丁（不改变 gfx1_SQ.pack 文件大小），让启动器走块增量而不是全量 3.5GB"""
import struct
import zlib
import hashlib
import os
import sys

from _patch_smart1534v2 import parse_index, xor_stream

PACK = r"D:\MabinogiPotato\package\gfx1_SQ.pack"
SRC = r"D:\g22\_tools\_smartcontent\_transparent_shining.dds"
NAME = r"gfx\gui\gui_shiningcoin_popup.dds"
EXPECT_SIZE = 3676964215

size0 = os.path.getsize(PACK)
print("补丁前大小:", size0)
if size0 != EXPECT_SIZE:
    print("!! 大小不是预期的 %d，中止" % EXPECT_SIZE)
    sys.exit(2)

with open(PACK, "rb") as f:
    head = f.read(544)
    idxSize = struct.unpack_from("<I", head, 516)[0]
    f.seek(0)
    idxbuf = bytearray(f.read(544 + idxSize))
idx = parse_index(idxbuf)
e = idx[NAME.lower()]
print("条目 hp=%d off=%d cs=%d us=%d seed=%d isc=%d" % (e["hp"], e["off"], e["cs"], e["us"], e["seed"], e["isc"]))

payload = open(SRC, "rb").read()
comp = zlib.compress(payload, 9)
enc = xor_stream(comp, e["seed"])
print("新明文 %d -> 压缩 %d -> 加密 %d (旧 cs=%d)" % (len(payload), len(comp), len(enc), e["cs"]))
if len(enc) > e["cs"]:
    print("!! 新数据比旧数据大，无法等长原地写入")
    sys.exit(3)

data_start = 544 + idxSize
with open(PACK, "r+b") as f:
    # 1) 原地覆盖数据（只覆盖前 len(enc) 字节，其余旧字节保留但不参与读取）
    f.seek(data_start + e["off"])
    f.write(enc)
    # 2) 改条目头：seed不变, zero=0, off不变, cs=新, us=不变, isc=1
    f.seek(e["hp"])
    f.write(struct.pack("<IIIIII", e["seed"], 0, e["off"], len(enc), len(payload), 1))
    # 3) 不动 524(数据区总长)、不动文件长度

print("已等长写入，文件大小:", os.path.getsize(PACK))

# 复核
with open(PACK, "rb") as f:
    head = f.read(544)
    idxSize2 = struct.unpack_from("<I", head, 516)[0]
    f.seek(0)
    ib2 = bytearray(f.read(544 + idxSize2))
    idx2 = parse_index(ib2)
    e2 = idx2[NAME.lower()]
    ds2 = 544 + idxSize2
    f.seek(ds2 + e2["off"])
    raw = f.read(e2["cs"])
got = zlib.decompress(xor_stream(raw, e2["seed"]), 15)
a = hashlib.sha256(got).hexdigest()
b = hashlib.sha256(payload).hexdigest()
print("verify cs=%d us=%d %s" % (e2["cs"], e2["us"], "match" if a == b else "MISMATCH"))
print("PACK sha256:", hashlib.sha256(open(PACK, "rb").read()).hexdigest() if os.path.getsize(PACK) < 1024**3 else "(过大，另行计算)")
