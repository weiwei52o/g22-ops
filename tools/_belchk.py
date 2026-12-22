import os,struct,zlib,re,sys
sys.path.insert(0,r"D:\g22\_tools\pack_tools")
import patch_pack as pp
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"; HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len); f.close(); ds=HL+list_len
raw=open(PACK,"rb").read()
names=[]; idx={}; p=0
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    seed,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); idx[nm.lower()]=(seed,o,cs,us,nm); names.append(nm); p+=64
print("=== 含 basicevent 的条目 ===")
for n in names:
    if "basicevent" in n.lower(): print("  ",n)
print("\n=== 含 basicevent 的 data 文件 ===")
for root,d,fs in os.walk(r"D:\MabinogiPotato\data"):
    for fn in fs:
        if "basicevent" in fn.lower(): print("  ",os.path.join(root,fn).replace(r"D:\MabinogiPotato\data\",""))
print("\n=== pack 内 local 目录结构统计 ===")
from collections import Counter
c=Counter()
for n in names:
    if n.lower().startswith("local\\"):
        parts=n.split("\\")
        c["\\".join(parts[:2])]+=1
for k,v in sorted(c.items()): print("  %-30s %d"%(k,v))
