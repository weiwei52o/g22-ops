import re
p1=r"D:\g22\_tools\_fix_preview_1206\newcharacter2renewal.xml"
t1=open(p1,"rb").read().decode("utf-16")
print("===== newcharacter2renewal 结构（前 120 行）=====")
for i,l in enumerate(t1.split("\r\n")[:120],1):
    s=l.strip()
    if s.startswith("<") or s.startswith("</"):
        print("%3d %s" % (i, s[:190]))
