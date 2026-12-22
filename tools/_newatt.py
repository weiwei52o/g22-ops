# -*- coding: utf-8 -*-
import os
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc)
        except Exception: pass
    return raw.decode("utf-8","replace")
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\db\NewAttendance2017Desc.xml"
t=load(p)
print("=== NewAttendance2017Desc.xml ===")
print(t[:4000])
