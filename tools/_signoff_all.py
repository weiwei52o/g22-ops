# -*- coding: utf-8 -*-
import os, re, shutil
import xml.etree.ElementTree as ET
roots=[r"D:\g22\_newshop\server\GameServer64_ch1",
       r"D:\g22\_newshop\server\GameServer64_house",
       r"D:\g22\_newshop\server\NpcClient_ch1",
       r"D:\g22\_newshop\server\NpcClient_house"]
OLD='<npcgroup name="caravanjoe_DailyLoginEvent2014" use="true" event="attendance_event_2014">'
NEW='<npcgroup name="caravanjoe_DailyLoginEvent2014" use="false" event="attendance_event_2014">'
EV=re.compile(r'<Event name="attendance_event_2014"[^>]*/>')
NEWEV='<Event name="attendance_event_2014" start_msg="" progress_msg="" end_msg="" />'

for r in roots:
    p=os.path.join(r,"data","db","NPC.xml")
    if not os.path.exists(p): print("缺",p); continue
    t=open(p,"rb").read().decode("utf-16")
    n=t.count(OLD); has_new=t.count(NEW)
    if n==1:
        bk=p+".bak_signoff_20261206"
        if not os.path.exists(bk): shutil.copy2(p,bk)
        t=t.replace(OLD,NEW); open(p,"wb").write(t.encode("utf-16"))
        print(f"NPC.xml 改完 {r.split(chr(92))[-1]}  use=false")
    elif has_new==1:
        print(f"NPC.xml 已是 false {r.split(chr(92))[-1]}")
    else:
        print(f"NPC.xml 未命中 old={n} new={has_new}  {r.split(chr(92))[-1]}")
    ET.parse(p)

    p2=os.path.join(r,"data","db","BasicEventList.xml")
    if os.path.exists(p2):
        t2=open(p2,"rb").read().decode("utf-16")
        m=EV.search(t2)
        if m and 'start_msg=""' not in m.group(0):
            bk=p2+".bak_signoff_20261206"
            if not os.path.exists(bk): shutil.copy2(p2,bk)
            t2=EV.sub(NEWEV,t2,count=1); open(p2,"wb").write(t2.encode("utf-16"))
            print(f"BasicEventList 清空 {r.split(chr(92))[-1]}")
        elif m:
            print(f"BasicEventList 已清空 {r.split(chr(92))[-1]}")
        else:
            print(f"BasicEventList 无该事件 {r.split(chr(92))[-1]}")
        ET.parse(p2)
