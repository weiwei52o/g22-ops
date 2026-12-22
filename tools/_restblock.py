# -*- coding: utf-8 -*-
import sys, zlib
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
b=get(r"local\xml\skillleveldescription.china.txt")
s=b.decode("utf-16","replace")
lines=s.split("\n")
print("总行", len(lines))
for i in range(42318,42348):
    print(f"{i}: {lines[i][:190]}")
