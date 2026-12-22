# -*- coding: utf-8 -*-
import os,re
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc)
        except Exception: pass
    return raw.decode("utf-8","replace")
base=r"D:\g22\_newshop\server\GameServer64_ch1\data\db"
p=os.path.join(base,"BasicEventList.xml")
t=load(p)
print("== BasicEventList 中 attend/daily 相关 Event ==")
for m in re.finditer(r'<Event\s+name="([^"]*)"[^>]*>', t):
    nm=m.group(1)
    if any(k in nm.lower() for k in ("attend","daily","checkin","signin","login")):
        s=m.start(); e=t.find("</Event>",s); e=e if e>0 else s+400
        print(t[s:min(e,s+500)].replace("\r",""))
        print("-"*60)
print("== 全文搜 '签到活动正在进行中' 与 353 ==")
for dp,dn,fn in os.walk(r"D:\g22\_newshop\server\GameServer64_ch1\data"):
    for f in fn:
        if not f.lower().endswith((".xml",".txt")): continue
        fp=os.path.join(dp,f)
        try:
            if os.path.getsize(fp)>8*1024*1024: continue
            x=load(fp)
        except Exception: continue
        if "签到活动正在进行中" in x:
            i=x.find("签到活动正在进行中")
            print("[HIT]",fp)
            print("   ",x[max(0,i-200):i+120].replace("\r","").replace("\n"," | "))
