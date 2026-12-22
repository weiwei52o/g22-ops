# -*- coding: utf-8 -*-
import re
p=r"D:\MabinogiPotato\data\db\urls.xml"
t=open(p,"rb").read().decode("utf-16")
m=re.search(r'<Url\s[^>]*>', t); tag=m.group(0)
attrs=dict(re.findall(r'([A-Za-z0-9_]+)="([^"]*)"', tag))
for k in ("ErinnOnQueryPage","ErinnOnGatePage","ErinnOnPostPage","MobileAuthEventPage","EventPage" ,"GachaLogUrl"):
    if k in attrs: print(f"{k}\n   {attrs[k]}\n")
