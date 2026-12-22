# -*- coding: utf-8 -*-
import re
def rd(p):
    raw=open(p,"rb").read()
    return (raw.decode("utf-16") if raw[:2] in (b"\xff\xfe",b"\xfe\xff") else raw.decode("utf-8-sig"))
for tag,p in [("server", r"D:\g22\server_yd\server\GameServer64_ch1\data\db\Skill\SkillInfo.xml"),
              ("client", r"D:\g22\_tools\_pkx\skillinfo.xml")]:
    s=rd(p)
    print("==",tag,"len",len(s),"Training出现",s.count("Training"),"Condition出现",s.count("Condition"))
    i=s.find('SkillID="10004"')
    print("  10004 段落尾部 400 字:")
    print("  ", s[i+300:i+900].replace("\n"," ")[:500])
