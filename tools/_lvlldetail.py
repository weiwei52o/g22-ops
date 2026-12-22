# -*- coding: utf-8 -*-
import sys, zlib, re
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
for fn in [r"local\xml\skill_leveldetail.china.txt", r"local\code\skill.china.txt"]:
    b=get(fn)
    s=b.decode("utf-16" if b[:2] in (b"\xff\xfe",b"\xfe\xff") else "utf-8","replace")
    print("==",fn,len(b),"add() 计数:",len(re.findall(r'\badd\(',s)))
    for kw in ["使用技能","采集鸡蛋"]:
        ms=[m for m in re.finditer(r'add\([^)]*'+kw+r'[^)]*\)', s)][:3]
        for m in ms: print("   ", m.group(0)[:160])
