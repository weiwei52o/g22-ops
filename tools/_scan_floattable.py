# -*- coding: utf-8 -*-
import struct
p=r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
data=open(p,"rb").read()
print("=== 连续 float 表扫描（>=6 个，0.8~4.0，非降，值有差异）===")
found=0; i=0
while i < len(data)-40:
    vals=[]; j=i; last=None
    while j < len(data)-4 and len(vals)<20:
        f=struct.unpack_from("<f",data,j)[0]
        if 0.8<=f<=4.0 and (last is None or f>=last):
            vals.append(f); last=f; j+=4
        else: break
    if len(vals)>=6 and len(set(vals))>=4:
        print("  off=0x%X len=%d %s"%(i,len(vals),[round(v,3) for v in vals]))
        found+=1
        if found>=15: break
        i=j+4
    else:
        i+=4
print("组数",found)
