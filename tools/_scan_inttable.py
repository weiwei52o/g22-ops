# -*- coding: utf-8 -*-
import struct, pefile
p=r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
data=open(p,"rb").read()
print("=== 连续 int 序列扫描（100~400，非降，>=6 个，值有差异）===")
found=0; i=0; n=len(data)
while i < n-32:
    vals=[]; j=i; last=None
    while j < n-4 and len(vals)<16:
        v=struct.unpack_from("<i",data,j)[0]
        if 100<=v<=400 and (last is None or v>=last):
            vals.append(v); last=v; j+=4
        else: break
    if len(vals)>=6 and len(set(vals))>=4:
        print("  off=0x%X %s"%(i,vals))
        found+=1
        if found>=20: break
        i=j+4
    else:
        i+=4
print("组数",found)

print("\n=== 连续 double 序列扫描（1.0~4.0，非降，>=6 个）===")
found2=0; i=0
while i < n-64:
    vals=[]; j=i; last=None
    while j < n-8 and len(vals)<16:
        v=struct.unpack_from("<d",data,j)[0]
        if 1.0<=v<=4.0 and (last is None or v>=last):
            vals.append(round(v,4)); last=v; j+=8
        else: break
    if len(vals)>=6 and len(set(vals))>=4:
        print("  off=0x%X %s"%(i,vals))
        found2+=1
        if found2>=15: break
        i=j+8
    else:
        i+=8
print("组数",found2)
