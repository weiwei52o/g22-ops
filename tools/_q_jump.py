# -*- coding: utf-8 -*-
import io,re
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
idx=[i for i,l in enumerate(lines) if re.search(r"assaultslash",l,re.I)]
print("hits:",len(idx))
for i in idx[:5]:
    print("--- line",i)
    for j in range(max(0,i-2), min(len(lines), i+14)):
        print(j, lines[j][:200])
