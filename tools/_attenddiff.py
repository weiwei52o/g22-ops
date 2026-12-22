# -*- coding: utf-8 -*-
import re
def rd(p):
    raw=open(p,"rb").read()
    if raw[:2] in (b"\xff\xfe",b"\xfe\xff"): return raw.decode("utf-16"),"utf-16"
    if raw[:3]==b"\xef\xbb\xbf": return raw.decode("utf-8-sig"),"utf-8-sig"
    return raw.decode("utf-8","replace"),"utf-8"
a=r"D:\g22\server_yd\server\LoginServer64\data\db\Attendance.xml"
b=r"D:\g22\server_yd\server\GameServer64_ch1\data\db\Attendance.xml"
sa,ea=rd(a); sb,eb=rd(b)
print("编码 Login:",ea," Game:",eb)
va=re.findall(r'AttendanceSet ID="(\d+)" TotalDay="(\d+)"', sa)
vb=re.findall(r'AttendanceSet ID="(\d+)" TotalDay="(\d+)"', sb)
print("Login 侧 非0套数:", sum(1 for _,v in va if int(v)>0), "/", len(va))
print("Game  侧 非0套数:", sum(1 for _,v in vb if int(v)>0), "/", len(vb))
md=dict(vb)
print("ID  Login  Game")
for i,v in va[:12]:
    print(f"  {i:>3}   {v:>3}   {md.get(i)}")
exe=r"D:\g22\server_yd\server\LoginServer64\LoginServer2.exe"
raw=open(exe,"rb").read()
for k in [b"Attendance", b"attendance.xml", b"Attendance.xml", b"NewAttendance2017Desc"]:
    print(k.decode(),"x",raw.count(k))
