# -*- coding: utf-8 -*-
import os
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc), enc
        except Exception: pass
    return None,None
root=r"D:\g22\_newshop\server\GameServer64_ch1\data\db"
for f in os.listdir(root):
    if not f.lower().endswith(".xml"): continue
    p=os.path.join(root,f)
    if os.path.getsize(p)>10*1024*1024: continue
    t,enc=load(p)
    if not t: continue
    low=t.lower()
    for kw in ("attendance","signin","checkin","qiandao"):
        i=low.find(kw)
        if i>=0:
            print(f"--- {f} [{enc}] {kw} @{i}")
            print("   ", t[max(0,i-160):i+200].replace("\r","").replace("\n"," | "))
