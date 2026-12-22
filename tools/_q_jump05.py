# -*- coding: utf-8 -*-
import io,re,math
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
start=[i for i,l in enumerate(lines) if l.startswith("15294\t")][0]
rows=[]
for i in range(start,len(lines)):
    body=lines[i].split("\t",1)[1] if "\t" in lines[i] else ""
    if not body.startswith("add("): break
    rows.append([(float(m.group(1)),int(m.group(2)),m.group(3)) for m in re.finditer(r'add\(\s*([\d.]+)\s*,\s*(\d+)\s*,\s*"([^"]*)"',body)])
ranks=["F","E","D","C","B","A","9","8","7","6","5","4","3","2","1"]
def mc(items,need=100.0):
    got=0.0;cnt=0
    for v,n,nm in sorted(items,key=lambda x:-x[0]):
        if got>=need: break
        k=min(n,int(math.ceil((need-got)/v-1e-9)))
        if k>0: got+=k*v; cnt+=k
    return cnt,got
print("\n=== 0.5 倍版：跳斩 E 级 ===")
for v,n,nm in rows[1]: print(f"  {nm[:14]}  +{v:g} ×{n}次 = {v*n:g}分")
c,g=mc(rows[1]); print(f"  升级最少 {c} 次（{g:.1f}分）")
tot=0
print("\n=== 0.5 倍版：E→1 每级最少次数 ===")
for idx in range(1,14):
    c,g=mc(rows[idx]); tot+=c
    print(f"  {ranks[idx]:>2}级 {c:>4}次")
print(f"E升到1合计最少 {tot} 次")
