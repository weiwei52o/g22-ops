import sys, struct, zlib, os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN=544
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
f=open(pack,"rb"); hdr=f.read(HEADER_LEN)
sig,fmt,packver,fcount,ft1,ft2=struct.unpack_from("<4siiiqQ",hdr,0)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
if data_len<0: data_len+= 1<<32
print("fmt=%d packver=%d count=%d list_len=%d data_len=%d size=%d"%(fmt,packver,count,list_len,data_len,os.path.getsize(pack)))
lb=f.read(list_len)
p=0; found=[]
for i in range(count):
    nt=lb[p]; p+=1
    if nt<=3:
        size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4:
        name=lb[p:p+0x5F]; p+=0x5F
    elif nt==5:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    else:
        print("bad nt",nt,"at",i); break
    rec=p
    seed,zero,off,csize,usize,flag=struct.unpack_from("<IIIIII",lb,rec)
    p+=64
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    low=nm.lower()
    if "skillleveldesc" in low or ("skill" in low and "description" in low):
        found.append((nm,seed,off,csize,usize,flag))
for x in found:
    print("ENTRY: name=%s seed=%d off=%d csize=%d usize=%d flag=%d"%x)
if found:
    nm,seed,off,csize,usize,flag=found[0]
    f.seek(HEADER_LEN+list_len+off)
    raw=f.read(csize)
    if flag==0:
        plain=raw
    else:
        try:
            plain=zlib.decompress(pp.mt_crypt(raw,seed))
        except Exception as e:
            plain=zlib.decompress(raw)
    print("decoded len=%d head=%r"%(len(plain),plain[:120]))
    txt=plain.decode("utf-16-le","replace")
    import re
    print("add count=%d"%len(re.findall(r"add\(",txt)))
    for line in txt.splitlines()[:6]: print("LINE:",line[:150])
f.close()
