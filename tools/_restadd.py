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
b=get(r"local\xml\skillleveldescription.china.txt")
s=b.decode("utf-16","replace")
# 休息相关的 add 行
for m in re.finditer(r'add\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*"([^"]*休息[^"]*)"\s*\)', s):
    print("REST:", m.group(0), "| 上下文:", s[max(0,m.start()-120):m.start()].replace("\n"," ")[-120:])
print("---- 含'休息'的 add 总数:", len(re.findall(r'add\([^)]*休息', s)))
# 找 10004 所在区块
i=s.find("10004")
print("10004 首次出现:", i)
if i>0: print(s[max(0,i-300):i+600].replace("\r",""))
