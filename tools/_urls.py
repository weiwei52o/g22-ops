# -*- coding: utf-8 -*-
import os
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc)
        except Exception: pass
    return raw.decode("utf-8","replace")
p=r"D:\MabinogiPotato\data\db\urls.xml"
if os.path.exists(p):
    t=load(p); print("len",len(t)); print(t[:3000])
