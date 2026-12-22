# -*- coding: utf-8 -*-
import io,re
p=r"D:\MabinogiPotato\data\local\xml\SkillLevelDescription.china.txt"
t=io.open(p,"r",encoding="utf-16").read()
print("has 跳斩:", "跳斩" in t)
for kw in ["跳斩","jump","slash","leap"]:
    c=len(re.findall(kw,t,re.I)); print(kw,c)
# 打印所有形如 [xxx] 的段头前40个
heads=re.findall(r"^\[([A-Za-z0-9_]+)\]",t,re.M)
print("head count",len(heads))
print(heads[:60])
