# -*- coding: utf-8 -*-
import shutil, re
base=r"D:\g22\_newshop\server\GameServer64_ch1\data\db"

# 1) NPC.xml: use="true" -> false （只改签到那组）
p=base+r"\NPC.xml"
shutil.copy2(p, p+r".bak_signoff_20261206")
raw=open(p,"rb").read()
t=raw.decode("utf-16")
old='<npcgroup name="caravanjoe_DailyLoginEvent2014" use="true" event="attendance_event_2014">'
new='<npcgroup name="caravanjoe_DailyLoginEvent2014" use="false" event="attendance_event_2014">'
assert t.count(old)==1, t.count(old)
t=t.replace(old,new)
open(p,"wb").write(t.encode("utf-16"))
print("NPC.xml 已改 use=false  size", len(t.encode("utf-16")))

# 2) BasicEventList.xml: 清空该事件三条文案
p2=base+r"\BasicEventList.xml"
shutil.copy2(p2, p2+r".bak_signoff_20261206")
r2=open(p2,"rb").read(); t2=r2.decode("utf-16")
pat=re.compile(r'<Event name="attendance_event_2014"[^>]*/>')
m=pat.search(t2)
print("原条目:", m.group(0) if m else "NOT FOUND")
new_ev='<Event name="attendance_event_2014" start_msg="" progress_msg="" end_msg="" />'
t2=pat.sub(new_ev, t2, count=1)
open(p2,"wb").write(t2.encode("utf-16"))
print("BasicEventList.xml 已清空文案  size", len(t2.encode("utf-16")))

# 3) 校验 XML 合法
import xml.etree.ElementTree as ET
for f in (p,p2):
    ET.parse(f); print("XML OK:", f.split("\\")[-1])
