# -*- coding: utf-8 -*-
import os
root=r"D:\g22\server_yd\server\LoginServer64"
pats={"ascii":b"Attendance","utf16":"Attendance".encode("utf-16-le"),"dbdir":b"data\\db","dbdir16":"data\\db".encode("utf-16-le")}
for dp,dn,fn in os.walk(root):
    for f in fn:
        if not f.lower().endswith((".exe",".dll")): continue
        p=os.path.join(dp,f)
        try: raw=open(p,"rb").read()
        except: continue
        hits={k:raw.count(v) for k,v in pats.items()}
        if any(hits.values()):
            print(os.path.relpath(p,root), hits)
