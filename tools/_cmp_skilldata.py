# -*- coding: utf-8 -*-
import sys, zlib, hashlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
data=pk["data"]; fmt=pk["fmt"]
def get(name):
    for e in pk["entries"]:
        if entry_name(e).lower()==name.lower():
            raw=data[e["off"]:e["off"]+e["csize"]]
            if fmt!=1: raw=mt_crypt(raw,e["seed"])
            b=zlib.decompress(raw)
            return b, hashlib.sha256(b).hexdigest()
    return None,None
srv=r"D:\g22\server_yd\server\GameServer64_ch1\data"
import os
for n in [r"local\xml\skill_leveldetail.china.txt", r"local\xml\skillleveldescription.china.txt",
          r"local\xml\skillinfo.china.txt", r"db\skill\skill_distribution.data"]:
    cb,ch = get(n)
    sp=os.path.join(srv,n)
    if os.path.exists(sp):
        sb=open(sp,"rb").read(); sh=hashlib.sha256(sb).hexdigest()
        same = "一致" if ch==sh else "不一致"
        print(f"{n}\n  client {len(cb) if cb else 0} {ch[:16] if ch else '-'}\n  server {len(sb)} {sh[:16]}\n  -> {same}")
    else:
        print(f"{n}\n  client {len(cb) if cb else 0} {ch[:16] if ch else '-'}\n  server 不存在")
