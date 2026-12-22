p=r"D:\g22\_tools\_fix_preview_1206\appearancechangeframe.xml"
t=open(p,"rb").read().decode("utf-16").replace("\r\n","\n")
lines=t.split("\n")
for i,l in enumerate(lines[:45],1):
    print("%3d %s" % (i, l.rstrip()[:190]))
