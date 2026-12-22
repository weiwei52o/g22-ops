# -*- coding: utf-8 -*-
import re, io
base=r"D:\g22\server_yd\server\LoginServer64\data\db"
# 1) Attendance.xml
p=base+r"\Attendance.xml"
raw=open(p,"rb").read()
s=raw.decode("utf-16") if raw[:2] in (b"\xff\xfe",b"\xfe\xff") else raw.decode("utf-8")
n=len(re.findall(r'TotalDay="\d+"', s))
s2=re.sub(r'TotalDay="(\d+)"', 'TotalDay="0"', s)
open(p,"wb").write(s2.encode("utf-16"))
print("Attendance: 改", n, "处 TotalDay -> 0")
# 2) NewAttendance2017Desc.xml
p2=base+r"\NewAttendance2017Desc.xml"
raw=open(p2,"rb").read()
s=raw.decode("utf-16") if raw[:2] in (b"\xff\xfe",b"\xfe\xff") else raw.decode("utf-8")
s2=s.replace('__locale="china" MaxDay="35"','__locale="china" MaxDay="0"')
open(p2,"wb").write(s2.encode("utf-16"))
print("NewAttendance2017Desc: MaxDay 35->0", s!=s2)
