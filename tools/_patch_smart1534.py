# -*- coding: utf-8 -*-
import struct, shutil, os, hashlib
PACK = r"D:\MabinogiPotato\package\470_SQ.pack"
JOBS = [
    (r"db\layout2\smartcontent\smartcontentarbeitframe.xml", r"D:\g22\_tools\_smartcontent\_cur4\new_arbeit_1534.xml"),
    (r"db\layout2\smartcontent\smartcontentmain.xml",        r"D:\g22\_tools\_smartcontent\_cur4\new_main_1534.xml"),
]
MAGIC = 195948570

def entries(buf):
    idxSize = struct.unpack_from("<I", buf, 516)[0]
    i = 544; res = {}
    while i + 65 <= 544 + idxSize:
        t = buf[i]
        if t < 4: ln = 16*(t+1); ns = i+1; nl = ln-1
        elif t == 4: ln = 96; ns = i+1; nl = 95
        else:
            n7 = struct.unpack_from("<H", buf, i+1)[0]; ln = n7+5; ns = i+5; nl = n7
        name = buf[ns:ns+nl].split(b"\x00")[0].decode("latin-1")
        res[name] = i + ln
        i += ln + 64
    return res

with open(PACK, "rb") as f:
    hdr = f.read(544)
    idxSize = struct.unpack_from("<I", hdr, 516)[0]
    idx = f.read(544 + idxSize - 544)
    dataStart = 544 + idxSize
    f.seek(0, 2); fileLen = f.tell()

pos = entries(hdr + idx)

with open(PACK, "r+b") as f:
    for name, src in JOBS:
        hp = pos[name]
        hb = bytearray(idx[hp - 544:hp - 544 + 64])
        oldOff = struct.unpack_from("<I", hb, 8)[0]
        oldSize = struct.unpack_from("<I", hb, 12)[0]
        payload = open(src, "rb").read()
        f.seek(0, 2); fileLen = f.tell()
        newOff = fileLen - dataStart
        f.seek(fileLen); f.write(payload)
        nh = bytearray(64)
        struct.pack_into("<I", nh, 0, MAGIC)
        struct.pack_into("<I", nh, 4, 0)
        struct.pack_into("<I", nh, 8, newOff)
        struct.pack_into("<I", nh, 12, len(payload))
        struct.pack_into("<I", nh, 16, len(payload))
        struct.pack_into("<I", nh, 20, 1)
        f.seek(544 + hp - 544); f.write(nh)
        print("patched %-52s %6d -> %6d  newOff=%d" % (name, oldSize, len(payload), newOff))
    f.seek(0, 2); total = f.tell()
    f.seek(524); f.write(struct.pack("<I", total - dataStart))
    print("pack size:", total)

# verify
with open(PACK, "rb") as f:
    h2 = f.read(544); idxSize2 = struct.unpack_from("<I", h2, 516)[0]
    idx2 = f.read(idxSize2); d2 = 544 + idxSize2
    pos2 = entries(h2 + idx2)
    for name, src in JOBS:
        hp = pos2[name]
        hb = idx2[hp - 544:hp - 544 + 64]
        off = struct.unpack_from("<I", hb, 8)[0]; sz = struct.unpack_from("<I", hb, 12)[0]
        f.seek(d2 + off); data = f.read(sz)
        a = hashlib.sha256(data).hexdigest(); b = hashlib.sha256(open(src, "rb").read()).hexdigest()
        print("verify", name, sz, "match" if a == b else "MISMATCH")