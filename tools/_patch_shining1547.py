# -*- coding: utf-8 -*-
"""1.5.47：把 gfx1_SQ.pack 内 gui_shiningcoin_popup.dds 替换为全透明（流式补丁，适配 3.6GB 大包）"""
import struct
import zlib
import shutil
import hashlib
import time
import os

from _patch_smart1534v2 import parse_index, xor_stream

PACK = r"D:\MabinogiPotato\package\gfx1_SQ.pack"
SRC = r"D:\g22\_tools\_smartcontent\_transparent_shining.dds"
NAME = r"gfx\gui\gui_shiningcoin_popup.dds"


def main():
    ts = time.strftime("%Y%m%d_%H%M%S")
    bak = PACK + ".bak_shining_" + ts
    print("备份中(3.6GB)…", bak, flush=True)
    shutil.copy2(PACK, bak)

    with open(PACK, "rb") as f:
        head = f.read(544)
        idxSize = struct.unpack_from("<I", head, 516)[0]
        f.seek(0)
        idxbuf = bytearray(f.read(544 + idxSize))
    idx = parse_index(idxbuf)
    e = idx[NAME.lower()]
    print("条目: off=%d cs=%d us=%d seed=%d isc=%d" % (e["off"], e["cs"], e["us"], e["seed"], e["isc"]))

    payload = open(SRC, "rb").read()
    print("新明文 %d 字节" % len(payload))
    comp = zlib.compress(payload, 9)
    enc = xor_stream(comp, e["seed"])

    data_start = 544 + idxSize
    with open(PACK, "r+b") as f:
        f.seek(0, os.SEEK_END)
        end = f.tell()
        new_off = end - data_start
        f.write(enc)
        f.seek(e["hp"])
        f.write(struct.pack("<IIIIII", e["seed"], 0, new_off, len(enc), len(payload), 1))
        f.seek(524)
        f.write(struct.pack("<I", (end + len(enc)) - data_start))
    print("已追加 cs=%d newOff=%d" % (len(enc), new_off))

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
    print("verify us=%d %s" % (e2["us"], "match" if a == b else "MISMATCH"))
    print("pack size:", os.path.getsize(PACK))


if __name__ == "__main__":
    main()
