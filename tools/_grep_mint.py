# -*- coding: utf-8 -*-
import os
roots=[r"D:\g22\_newshop\server\GameServer64_ch1\data\script",
       r"D:\g22\_newshop\server\GameServer64_ch1\data\db"]
kw=[b"eventattendance", b"basiceventlist.353", b"basiceventlist.352", b"attendance_event", b"Attendance"]
hits={}
for root in roots:
    for dp,dn,fn in os.walk(root):
        for f in fn:
            p=os.path.join(dp,f)
            try:
                if os.path.getsize(p)>20*1024*1024: continue
                b=open(p,"rb").read()
            except Exception: continue
            for k in kw:
                if k in b:
                    hits.setdefault(k.decode(),[]).append(p)
for k,v in hits.items():
    print("==",k,len(v))
    for x in v[:12]: print("   ",x)
