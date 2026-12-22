# -*- coding: utf-8 -*-
import io
def load(p):
    raw=open(p,"rb").read()
    for enc in ("utf-16","utf-8-sig","gbk"):
        try: return raw.decode(enc), enc
        except Exception: pass
    return raw.decode("utf-8","replace"),"?"
for p in [r"D:\g22\_newshop\server\GameServer64_ch1\data\db\BasicEventList.xml",
          r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Attendance.xml"]:
    t,enc=load(p)
    print("="*20, p, enc, len(t))
    print(t[:1800])
    print("....")
