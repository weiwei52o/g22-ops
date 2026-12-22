# -*- coding: utf-8 -*-
import io,re,math,zlib,sys
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt"
raw=open(p,"rb").read()
t=raw.decode("utf-16")
print("size", len(raw), "B  bom", raw[:2].hex())
cz=len(pp.mt_crypt(zlib.compress(t.encode("utf-16"),9),240822))
print("packed", cz, "B  limit(321809)=", cz<=321809)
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
det=[]
for i in range(1,14):
    det.append(f"{lv[i]}={mc(rows[i])}")
print("跳斩E级:", " + ".join(f"{v:g}x{n}" for v,n in rows[1]))
print("各级最少:", " ".join(det))
print("E→1 合计:", sum(mc(rows[i]) for i in range(1,14)), "次")
print("E级单独:", mc(rows[1]), "次")
# 全局校验
adds=[(float(m.group(1)),int(m.group(2))) for m in re.finditer(r'add\(\s*([\d.]+)\s*,\s*(\d+)\s*,',t)]
print("总add条数", len(adds), "总分", round(sum(a*b for a,b in adds),1))
