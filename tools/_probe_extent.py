import struct
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"
f=open(PACK,"rb"); h=f.read(544); f.seek(544)
count,list_len=struct.unpack_from("<ii",h,512)
lb=f.read(list_len); ds=544+list_len; data=f.read(); f.close()
p=0; mx=0; over=[]
for i in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    elif nt==5:
        n=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+n]; p+=n
    seed,zero,off,csize,usize,flag=struct.unpack_from("<IIIIII",lb,p); p+=64
    end=off+csize
    if end>mx: mx=end
    if end>426012688: over.append((name.split(b"\0")[0].decode("ascii","replace"),off,csize))
print("数据区实际长度",len(data),"条目最远末端",mx,"原区间长度",426012688)
print("超出原区间的条目数",len(over))
for o in over[:10]: print("  ",o)
