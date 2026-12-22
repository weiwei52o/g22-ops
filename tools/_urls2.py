# -*- coding: utf-8 -*-
import re
p=r"D:\MabinogiPotato\data\db\urls.xml"
raw=open(p,"rb").read()
t=raw.decode("utf-16")
m=re.search(r'<Url\s[^>]*>', t)
tag=m.group(0)
attrs=re.findall(r'([A-Za-z0-9_]+)="([^"]*)"', tag)
print("共属性",len(attrs))
for k,v in attrs:
    if any(x in k.lower() for x in ("event","attend","check","sign","banner","notice","login","home","first")):
        print(f"{k} = {v[:160]}")
print("\n--- 所有属性名 ---")
print(", ".join(k for k,v in attrs))
