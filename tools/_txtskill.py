# -*- coding: utf-8 -*-
import sys, zlib, io, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
data=pk["data"]; fmt=pk["fmt"]
def get(name):
    for e in pk["entries"]:
        if entry_name(e).lower()==name.lower():
            raw=data[e["off"]:e["off"]+e["csize"]]
            if fmt!=1: raw=mt_crypt(raw,e["seed"])
            return zlib.decompress(raw)
for n in [r"local\xml\skillleveldescription.china.txt", r"local\xml\skill_leveldetail.china.txt"]:
    b=get(n)
    enc = "utf-16" if b[:2] in (b"\xff\xfe",b"\xfe\xff") else "utf-8"
    s=b.decode(enc,"replace")
    print("==", n, len(b), enc)
    for kw in ["使用休息技能","采集鸡蛋","鸡蛋"]:
        idxs=[m.start() for m in re.finditer(kw,s)][:2]
        for i in idxs:
            print("  [",kw,"]", s[max(0,i-160):i+160].replace("\n"," "))
