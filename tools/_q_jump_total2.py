# -*- coding: utf-8 -*-
import io,re,math
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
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
        take=min(n, int(math.ceil((need-got)/v - 1e-9)))
        if take<=0: continue
        got+=take*v; cnt+=take
        detail.append((name, v, take, n))
    return cnt, got, detail
tot_min=0; tot_all=0
for idx in range(1,14):
    items=rows[idx]
    c,g,det=min_cnt(items)
    allc=sum(n for v,n,_ in items)
    tot_min+=c; tot_all+=allc
    ds="；".join(f"{nm[:10]} ×{take}次({v:g}分/次, 上限{n})" for nm,v,take,n in det)
    print(f"{ranks[idx]:>2}级  最少{c:>4}次  得分{g:6.2f}  全做满{allc:>4}次  {ds}")
print("-"*70)
print(f"E升到1共13级：最少累计 {tot_min} 次；全部条目做满 {tot_all} 次")
# 另外给出：只刷"技能使用成功"一项的总次数
only=sum(rows[idx][0][1] for idx in range(1,14) if rows[idx] and "技能使用成功" in rows[idx][0][2])
print(f"若只靠「技能使用成功」项：{only} 次（每级首条即该项）")
