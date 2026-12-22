# -*- coding: utf-8 -*-
import re
base = r"D:\g22\_backup\lemon_partner_fix_20261205"

def norm(s):
    s = s.strip()
    s = s.replace(" ", "").replace("\u3000","")
    m = re.match(r'^(?:宠物卡|伙伴卡|伙伴)\s*[\[【(](.+?)[\]】)]$', s)
    if m: s = m.group(1)
    s = s.replace("宠物卡","").replace("伙伴卡","").replace("伙伴","")
    return s.strip()

pets = []
for line in open(base+r"\petrace_all.tsv", encoding="utf-8"):
    line=line.rstrip("\n")
    if not line: continue
    a,b = line.split("\t",1)
    pets.append((int(a), b))

pet_by_norm = {}
for rid,name in pets:
    k = norm(name)
    pet_by_norm.setdefault(k, []).append((rid,name))

prods=[]
for line in open(base+r"\products_todo.tsv", encoding="utf-8"):
    line=line.rstrip("\n")
    if not line: continue
    a,b,c = line.split("\t")
    prods.append((a,b,int(c)))

uniq=[]; multi=[]; none=[]
for sc,name,cls in prods:
    k = norm(name)
    hit = pet_by_norm.get(k)
    if not hit:
        none.append((sc,name,cls,k)); continue
    if len(hit)==1:
        uniq.append((sc,name,cls,hit[0][0]))
    else:
        multi.append((sc,name,cls,hit))

print(f"商品总数 {len(prods)} | 唯一匹配 {len(uniq)} | 多匹配 {len(multi)} | 无匹配 {len(none)}")

print("\n=== 多匹配(需定规则) 全部 ===")
for sc,name,cls,hit in multi:
    print(f"  {sc} {name} ({cls}) -> {hit}")

print("\n=== 无匹配 全部 ===")
for sc,name,cls,k in none:
    print(f"  {sc} {name} ({cls}) norm={k}")

# 导出唯一匹配
with open(base+r"\switch_uniq.tsv","w",encoding="utf-8",newline="") as f:
    for sc,name,cls,rid in uniq:
        f.write(f"{sc}\t{name}\t{cls}\t{rid}\n")
print("\n已导出 switch_uniq.tsv")
