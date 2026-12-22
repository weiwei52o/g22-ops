# -*- coding: utf-8 -*-
import re, io
def rd(p):
    raw=open(p,"rb").read()
    return (raw.decode("utf-16") if raw[:2] in (b"\xff\xfe",b"\xfe\xff") else raw.decode("utf-8-sig"))
cp=r"D:\g22\_tools\_pkx\skillinfo.xml"
s=rd(cp)
i=s.find('SkillID="10004"')
j=s.find('<Skill ', i+10)
print("=== client Rest 段落 (len", j-i, ") ===")
seg=s[i-40:min(j, i+4000)]
io.open(r"D:\g22\_tools\_pkx\rest_client.txt","w",encoding="utf-8").write(s[i-200:i+6000])
print(seg[:2500])
