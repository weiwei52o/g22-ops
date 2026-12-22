# -*- coding: utf-8 -*-
"""1.5.46：关闭左下角雪花按钮（限量版活动入口）—— 注释 eventpopupbuttonlistview 三个 limited_edition 块"""
import struct
import zlib
import shutil
import hashlib
import time

from _patch_smart1534v2 import load, parse_index, read_entry, xor_stream

PACK = r"D:\MabinogiPotato\package\470_SQ.pack"
JOBS = [
    (r"db\layout2\event\eventpopupbuttonlistview.xml", r"D:\g22\_tools\_smartcontent\_cur4\new_eplv_1546.xml"),
]


def main():
    ts = time.strftime("%Y%m%d_%H%M%S")
    shutil.copy2(PACK, PACK + ".bak_limited_" + ts)
    buf = load(PACK)
    data_start = 544 + struct.unpack_from("<I", buf, 516)[0]
    idx = parse_index(buf)

    for name, src in JOBS:
        e = idx[name.lower()]
        payload = open(src, "rb").read()
        try:
            cur = read_entry(buf, data_start, e)
            print("当前条目可读: %-55s us=%d 明文=%d" % (name, e["us"], len(cur)))
        except Exception as ex:
            print("!! 当前条目读取异常: %s" % ex)

        comp = zlib.compress(payload, 9)
        enc = xor_stream(comp, e["seed"])
        new_off = len(buf) - data_start
        buf += enc
        struct.pack_into("<IIIIII", buf, e["hp"], e["seed"], 0, new_off, len(enc), len(payload), 1)
        print("patched %-55s cs=%d us=%d newOff=%d" % (name, len(enc), len(payload), new_off))

    struct.pack_into("<I", buf, 524, len(buf) - data_start)
    with open(PACK, "wb") as f:
        f.write(buf)
    print("pack size:", len(buf))

    buf2 = load(PACK)
    ds2 = 544 + struct.unpack_from("<I", buf2, 516)[0]
    idx2 = parse_index(buf2)
    ok = True
    for name, src in JOBS:
        e = idx2[name.lower()]
        got = read_entry(buf2, ds2, e)
        a = hashlib.sha256(got).hexdigest()
        b = hashlib.sha256(open(src, "rb").read()).hexdigest()
        print("verify %-55s us=%d %s" % (name, e["us"], "match" if a == b else "MISMATCH"))
        ok = ok and a == b
    print("ALL OK" if ok else "VERIFY FAILED")


if __name__ == "__main__":
    main()
