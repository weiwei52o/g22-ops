# -*- coding: utf-8 -*-
import os,sys
ROOTS=[r"D:\MabinogiPotato\data", r"D:\MabinogiPotato\local"]
KEY=["签到活动","签到"]
def scan(path):
    raw=open(path,"rb").read()
    texts=[]
    for enc in ("utf-16","utf-8-sig","gbk"):
        try:
            texts.append((enc, raw.decode(enc)))
        except Exception:
            pass
    for enc,t in texts:
        for kw in KEY:
            i=t.find(kw)
            if i>=0:
                s=max(0,i-120); e=min(len(t),i+160)
                print(f"[{enc}] {path}")
                print("   ..."+t[s:e].replace("\r","").replace("\n"," | ")+"...")
                return
n=0
for root in ROOTS:
    if not os.path.isdir(root): continue
    for dp,dn,fn in os.walk(root):
        for f in fn:
            if not f.lower().endswith((".xml",".txt",".dat",".json")): continue
            p=os.path.join(dp,f)
            try:
                if os.path.getsize(p)>40*1024*1024: continue
                scan(p); n+=1
            except Exception: pass
print("scanned",n)
