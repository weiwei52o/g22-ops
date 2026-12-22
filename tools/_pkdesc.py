# -*- coding: utf-8 -*-
import sys, re, zlib, io, os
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
    return None
buf=get(r"db\newattendance2017desc.xml")
print("客户端 newattendance2017desc.xml", len(buf) if buf else None)
s=buf.decode("utf-16","replace") if buf[:2] in (b"\xff\xfe",b"\xfe\xff") else buf.decode("utf-8","replace")
io.open(r"D:\g22\_tools\_pkx\newattendance2017desc_client.xml","w",encoding="utf-8").write(s)
print(s[:1500])
