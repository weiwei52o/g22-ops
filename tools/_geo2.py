p1=r"D:\g22\_tools\_fix_preview_1206\newcharacter2renewal.xml"
t1=open(p1,"rb").read().decode("utf-16")
lines=t1.split("\r\n")
print("===== 120~148 =====")
for i in range(119,len(lines)):
    s=lines[i].strip()
    if s: print("%3d %s" % (i+1, s[:200]))
