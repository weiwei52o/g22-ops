# -*- coding: utf-8 -*-
"""客户端 pack 签到配置清零：attendance.xml 全部 TotalDay=0；newattendance2017desc.xml MaxDay=0"""
import re, io, os

OUT = r"D:\g22\_tools\_out"

# 1) attendance.xml
p1 = os.path.join(OUT, "db_attendance.xml")
raw = open(p1, "rb").read()
t = raw.decode("utf-16")
n1 = len(re.findall(r'TotalDay="\d+"', t))
t2 = re.sub(r'(<AttendanceSet\b[^>]*?)TotalDay="\d+"', r'\1TotalDay="0"', t)
n2 = len(re.findall(r'TotalDay="0"', t2))
open(os.path.join(OUT, "new_attendance.xml"), "wb").write(t2.encode("utf-16"))
print(f"attendance.xml: {len(raw)} -> TotalDay 共 {n1} 个，改后为 0 的 {n2} 个，新大小 {len(t2.encode('utf-16'))}")

# 2) newattendance2017desc.xml
p2 = os.path.join(OUT, "db_newattendance2017desc.xml")
raw2 = open(p2, "rb").read()
t3 = raw2.decode("utf-16")
old = 'MaxDay="35"'
if old in t3:
    t4 = t3.replace(old, 'MaxDay="0"', 1)
    open(os.path.join(OUT, "new_newattendance2017desc.xml"), "wb").write(t4.encode("utf-16"))
    print(f"newattendance2017desc.xml: {len(raw2)} -> MaxDay=0，新大小 {len(t4.encode('utf-16'))}")
else:
    print("MaxDay=35 未找到", re.findall(r'MaxDay="\d+"', t3))
