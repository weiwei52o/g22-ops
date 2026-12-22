# -*- coding: utf-8 -*-
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc)
        except Exception: pass
    return raw.decode("utf-8","replace")
for p in [r"D:\MabinogiPotato\data\local\xml\BasicEventList.china.txt",
          r"D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\BasicEventList.china.txt"]:
    t=load(p)
    print("===",p)
    for ln in t.splitlines():
        s=ln.split("\t")
        if s and s[0].strip() in ("807","814","821","352","353","354"):
            print(ln.strip()[:200])
