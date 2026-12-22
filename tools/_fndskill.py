# -*- coding: utf-8 -*-
import re
def rd(p):
    raw=open(p,"rb").read()
    return (raw.decode("utf-16") if raw[:2] in (b"\xff\xfe",b"\xfe\xff") else raw.decode("utf-8-sig"))
cp=r"D:\g22\_tools\_pkx\skillinfo.xml"
sp=r"D:\g22\server_yd\server\GameServer64_ch1\data\db\Skill\SkillInfo.xml"
for tag,p in [("client",cp),("server",sp)]:
    s=rd(p)
    print("==",tag,len(s))
    for m in re.finditer(r'<Skill\s+([^>]*?)>', s):
        a=m.group(1)
        en=re.search(r'SkillEngName="([^"]*)"',a)
        sid=re.search(r'SkillID="(\d+)"',a)
        if en and re.search(r'rest|egg|gathering', en.group(1), re.I):
            print("  ",sid.group(1) if sid else "?", en.group(1))
