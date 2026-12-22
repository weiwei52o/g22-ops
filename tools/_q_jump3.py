# -*- coding: utf-8 -*-
import io,re
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
idx=[i for i,l in enumerate(lines) if "跳斩" in l]
print("lines:",len(idx),"first idx",idx[:5])
for i in idx[:3]:
    print("==== ctx at",i)
    for j in range(max(0,i-6), min(len(lines), i+8)):
        print(j,"|",lines[j][:260])
