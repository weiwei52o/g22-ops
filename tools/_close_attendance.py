# -*- coding: utf-8 -*-
import os, re, shutil
import xml.etree.ElementTree as ET

roots = [r"D:\g22\_newshop\server\GameServer64_ch1",
         r"D:\g22\_newshop\server\GameServer64_house",
         r"D:\g22\_newshop\server\NpcClient_ch1",
         r"D:\g22\_newshop\server\NpcClient_house"]

for r in roots:
    # 1) NewAttendance2017Desc.xml : MaxDay 29 -> 0
    p = os.path.join(r, "data", "db", "NewAttendance2017Desc.xml")
    if not os.path.exists(p):
        print("缺", p); continue
    raw = open(p, "rb").read()
    had_bom = raw[:2] == b"\xff\xfe"
    t = raw.decode("utf-16")
    old = 'MaxDay="29"'
    if old in t:
        bk = p + ".bak_signoff_20261206"
        if not os.path.exists(bk): shutil.copy2(p, bk)
        t = t.replace(old, 'MaxDay="0"', 1)
        open(p, "wb").write(t.encode("utf-16"))
        print(f"NewAttendance2017Desc MaxDay=0  {r.split(chr(92))[-1]}  ({len(t.encode('utf-16'))} B, bom={had_bom})")
    else:
        print(f"NewAttendance2017Desc 已改或无该值  {r.split(chr(92))[-1]}  MaxDay0={'MaxDay=\"0\"' in t}")
    ET.parse(p)

    # 2) Attendance.xml : TotalDay 30 -> 0
    p2 = os.path.join(r, "data", "db", "Attendance.xml")
    if not os.path.exists(p2):
        print("缺", p2); continue
    t2 = open(p2, "rb").read().decode("utf-16")
    n = t2.count('TotalDay="30"')
    if n:
        bk = p2 + ".bak_signoff_20261206"
        if not os.path.exists(bk): shutil.copy2(p2, bk)
        t2 = t2.replace('TotalDay="30"', 'TotalDay="0"')
        open(p2, "wb").write(t2.encode("utf-16"))
        print(f"Attendance TotalDay=0 x{n}  {r.split(chr(92))[-1]}")
    else:
        print(f"Attendance 已改或无该值  {r.split(chr(92))[-1]}")
    ET.parse(p2)
