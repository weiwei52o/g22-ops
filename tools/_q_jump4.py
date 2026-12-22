# -*- coding: utf-8 -*-
import io,re
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
print("=== 13100-13130 ===")
for j in range(13100,13131):
    print(j,"|",lines[j][:170])
