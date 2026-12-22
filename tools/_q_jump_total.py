# -*- coding: utf-8 -*-
import io,re,math
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
# 收集跳斩段：从 15294 起连续的 add 行
start=None
for i,l in enumerate(lines):
    if l.startswith("15294\t"): start=i; break
rows=[]
for i in range(start, len(lines)):
    body=lines[i].split("\t",1)[1] if "\t" in lines[i] else ""
    if not body.startswith("add("): break
    items=[]
    for m in re.finditer(r'add\(\s*([\d.]+)\s*,\s*(\d+)\s*,\s*"([^"]*)"', body):
        items.append((float(m.group(1)), int(m.group(2)), m.group(3)))
    rows.append(items)
ranks=["F","E","D","C","B","A","9","8","7","6","5","4","3","2","1"]
print("levels parsed:", len(rows))
def min_cnt(items, need=100.0):
    got=0.0; cnt=0; detail=[]
    for v,n,name in sorted(items, key=lambda x:-x[0]):
        if got>=need: break
        take=min(n, math.ceil((need-got)/v - 1e-9))
        got+=take*v; cnt+=take
        detail.append((name, v, take, n))
    return cnt, got, detail
tot_min=0; tot_all=0
print("%-3s %-6s %-8s %-8s %s"%("rank","最少次数","得分","全做满","明细"))
for idx in range(1,14):   # E(1) .. 2级(13)
    items=rows[idx]
    c,g,det=min_cnt(items)
    allc=sum(n for v,n,_ in items)
    tot_min+=c; tot_all+=allc
    print("%-3s %-8d %-8.2f %-8d %s"%(ranks[idx], c, g, allc, " | ".join("%s %.3g%%x%d用%d/%d"%(nm[:8],v,take,n) for nm,v,take,n in det)))
print("-"*60)
print("E -> 1 共 13 级；最少总次数 = %d；全做满总次数 = %d"%(tot_min, tot_all))
