# -*- coding: utf-8 -*-
import sys, zlib, io, os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
data=pk["data"]; fmt=pk["fmt"]
os.makedirs(r"D:\g22\_tools\_pkx",exist_ok=True)
def get(name):
    for e in pk["entries"]:
        if entry_name(e).lower()==name.lower():
            raw=data[e["off"]:e["off"]+e["csize"]]
            if fmt!=1: raw=mt_crypt(raw,e["seed"])
            return zlib.decompress(raw)
    return None
for n in [r"db\skill\skillinfo.xml", r"db\skill\skillleveldescription.xml"]:
    b=get(n)
    print(n, len(b) if b else "缺失")
    if b:
        fn=os.path.join(r"D:\g22\_tools\_pkx", os.path.basename(n))
        open(fn,"wb").write(b)
        s=b.decode("utf-16","replace") if b[:2] in (b"\xff\xfe",b"\xfe\xff") else b.decode("utf-8","replace")
        print(s[:700].replace("\r",""))
        print("...")
