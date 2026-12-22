import os, io
roots=[r"D:\g22\_newshop\server"]
needles=[b"luoqishop", b"VipCheck"]
for root in roots:
    for dp,dn,fn in os.walk(root):
        if "\\Log\\" in dp or "\\Log" == dp[-4:]: continue
        for f in fn:
            if f.lower().endswith((".log",".noti",".cri",".txt")) and ("Log" in dp): continue
            p=os.path.join(dp,f)
            try:
                if os.path.getsize(p)>120*1024*1024: continue
                b=io.open(p,"rb").read().lower()
            except Exception: continue
            if b"luoqishop" in b or b"vipcheck" in b:
                print(p, os.path.getsize(p))
