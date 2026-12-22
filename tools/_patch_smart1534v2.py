# -*- coding: utf-8 -*-
"""正确的 470_SQ.pack 单条目补丁：zlib 压缩 + MT19937 XOR 加密，保留头部其余字段。

上一版 _patch_smart1534.py 的致命错误：直接写入明文 XML、seed 写 0、isc 写 1，
客户端按"XOR 解密 + zlib 解压"读取 → 解压失败 → 智能资讯整个面板打不开。
"""
import struct
import zlib
import shutil
import hashlib
import time

PACK = r"D:\MabinogiPotato\package\470_SQ.pack"
JOBS = [
    (r"db\layout2\smartcontent\smartcontentarbeitframe.xml",
     r"D:\g22\_tools\_smartcontent\_cur4\new_arbeit_1534.xml"),
    (r"db\layout2\smartcontent\smartcontentmain.xml",
     r"D:\g22\_tools\_smartcontent\_cur4\new_main_1534.xml"),
    (r"db\smartcontentcategory_china.xml",
     r"D:\g22\_tools\_smartcontent\_cur4\new_cat.xml"),
]

SEED_XOR = 0xA9C36DE1


class MT19937:
    def __init__(self, seed):
        self.mt = [0] * 624
        self.idx = 624
        self.mt[0] = seed & 0xFFFFFFFF
        for i in range(1, 624):
            self.mt[i] = (1812433253 * (self.mt[i - 1] ^ (self.mt[i - 1] >> 30)) + i) & 0xFFFFFFFF

    def gen(self):
        if self.idx >= 624:
            for i in range(624):
                y = (self.mt[i] & 0x80000000) | (self.mt[(i + 1) % 624] & 0x7FFFFFFF)
                self.mt[i] = self.mt[(i + 397) % 624] ^ (y >> 1) ^ (0x9908B0DF if y & 1 else 0)
            self.idx = 0
        y = self.mt[self.idx]
        self.idx += 1
        y ^= y >> 11
        y ^= (y << 7) & 0x9D2C5680
        y ^= (y << 15) & 0xEFC60000
        y ^= y >> 18
        return y & 0xFFFFFFFF


def xor_stream(data, seed):
    mt = MT19937(((seed << 7) ^ SEED_XOR) & 0xFFFFFFFF)
    out = bytearray(len(data))
    for i, b in enumerate(data):
        out[i] = b ^ (mt.gen() & 0xFF)
    return bytes(out)


def load(path):
    with open(path, "rb") as f:
        return bytearray(f.read())


def parse_index(buf):
    """返回 name -> dict(hp=头部绝对偏移, seed, zero, off, cs, us, isc)"""
    idxSize = struct.unpack_from("<I", buf, 516)[0]
    i = 544
    res = {}
    while i + 65 <= 544 + idxSize:
        t = buf[i]
        if t < 4:
            ln = 16 * (t + 1); ns = i + 1; nl = ln - 1
        elif t == 4:
            ln = 96; ns = i + 1; nl = 95
        else:
            n7 = struct.unpack_from("<H", buf, i + 1)[0]; ln = n7 + 5; ns = i + 5; nl = n7
        name = bytes(buf[ns:ns + nl]).split(b"\x00")[0].decode("latin-1")
        hp = i + ln
        seed, zero, off, cs, us, isc = struct.unpack_from("<IIIIII", buf, hp)
        res[name.lower()] = dict(hp=hp, seed=seed, zero=zero, off=off, cs=cs, us=us, isc=isc)
        i += ln + 64
    return res


def read_entry(buf, data_start, e):
    raw = bytes(buf[data_start + e["off"]:data_start + e["off"] + e["cs"]])
    if e["isc"]:
        return zlib.decompress(xor_stream(raw, e["seed"]), 15)
    return xor_stream(raw, e["seed"]) if e["seed"] else raw


def main():
    ts = time.strftime("%Y%m%d_%H%M%S")
    shutil.copy2(PACK, PACK + ".bak_v2_" + ts)
    buf = load(PACK)
    data_start = 544 + struct.unpack_from("<I", buf, 516)[0]
    idx = parse_index(buf)

    for name, src in JOBS:
        e = idx[name.lower()]
        payload = open(src, "rb").read()

        # 自检：现有条目当前可正确解密解压
        try:
            cur = read_entry(buf, data_start, e)
            print("当前条目可读: %-50s us=%d 明文=%d" % (name.split("\\")[-1], e["us"], len(cur)))
        except Exception as ex:
            print("!! 当前条目已损坏（预期，上一版写入的是明文）: %s" % ex)

        comp = zlib.compress(payload, 9)
        enc = xor_stream(comp, e["seed"])
        new_off = len(buf) - data_start
        buf += enc
        # 只改前 24 字节，@24..63 保留
        struct.pack_into("<IIIIII", buf, e["hp"], e["seed"], 0, new_off, len(enc), len(payload), 1)
        print("patched %-50s cs=%d us=%d newOff=%d seed=%d"
              % (name.split("\\")[-1], len(enc), len(payload), new_off, e["seed"]))

    total = len(buf)
    struct.pack_into("<I", buf, 524, total - data_start)
    with open(PACK, "wb") as f:
        f.write(buf)
    print("pack size:", total)

    # 复核
    buf2 = load(PACK)
    ds2 = 544 + struct.unpack_from("<I", buf2, 516)[0]
    idx2 = parse_index(buf2)
    ok = True
    for name, src in JOBS:
        e = idx2[name.lower()]
        try:
            got = read_entry(buf2, ds2, e)
        except Exception as ex:
            print("verify FAIL 解压异常", name, ex); ok = False; continue
        a = hashlib.sha256(got).hexdigest()
        b = hashlib.sha256(open(src, "rb").read()).hexdigest()
        print("verify %-50s us=%d %s" % (name.split("\\")[-1], e["us"], "match" if a == b else "MISMATCH"))
        ok = ok and a == b
    print("ALL OK" if ok else "VERIFY FAILED")


if __name__ == "__main__":
    main()
