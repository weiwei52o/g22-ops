# -*- coding: utf-8 -*-
import math,re,zlib,sys
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt"
raw=open(p,"rb").read(); t=raw.decode("utf-16")
cz=len(pp.mt_crypt(zlib.compress(t.encode("utf-16"),9),240822))
print("unpacked", len(raw), "B   packed", cz, "B   cap(334741)=", cz<=334741, " 余量", 334741-cz)
lines=t.splitlines()
s=[i for i,l in enumerate(lines) if l.startswith("15294\t")][0]
rows=[]
for i in range(s,len(lines)):
    b=lines[i].split("\t",1)[1] if "\t" in lines[i] else ""
    if not b.startswith("add("): break
    rows.append([(float(m.group(1)),int(m.group(2))) for m in re.finditer(r'add\(\s*([\d.]+)\s*,\s*(\d+)\s*,',b)])
def mc(it,need=100.0):
    got=0.0;c=0
    for v,n in sorted(it,key=lambda x:-x[0]):
        if got>=need: break
        k=min(n,int(math.ceil((need-got)/v-1e-9)))
        if k>0: got+=k*v; c+=k
    return c
lv="FEDCBA987654321"
print("跳斩E级:", " + ".join(f"{v:g}x{n}" for v,n in rows[1]))
print("各级:", " ".join(f"{lv[i]}={mc(rows[i])}" for i in range(1,14)))
print("E→1 合计:", sum(mc(rows[i]) for i in range(1,14)))
