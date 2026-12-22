import os,struct,zlib,sys
sys.path.insert(0,r"D:\g22\_tools\pack_tools")
import patch_pack as pp
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"; HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len); f.close(); ds=HL+list_len
raw=open(PACK,"rb").read()
idx={}; p=0
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    seed,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); idx[nm.lower()]=(seed,o,cs,us); p+=64
def pk(key):
    k=key.lower(); seed,o,cs,us=idx[k]
    blob=raw[ds+o:ds+o+cs]
    try: blob=pp.mt_crypt(blob,seed)
    except Exception: pass
    try: return zlib.decompress(blob)
    except Exception: return blob
def dec(b):
    if b[:2] in (b"\xff\xfe",b"\xfe\xff"): return b.decode("utf-16")
    if len(b)>8 and b.count(b"\x00")>len(b)*0.25: return b.decode("utf-16-le")
    return b.decode("utf-8-sig")
pd=pk("db\\urls.xml"); dd=open(r"D:\MabinogiPotato\data\db\urls.xml","rb").read()
P=dec(pd).replace("\r\n","\n").split("\n"); D=dec(dd).replace("\r\n","\n").split("\n")
print("pack 行数",len(P),"data 行数",len(D))
print("\n=== pack urls.xml 全部行(截断120) ===")
for i,l in enumerate(P):
    if l.strip(): print("%3d| %s"%(i+1,l[:120]))
print("\n=== data urls.xml 全部行(截断120) ===")
for i,l in enumerate(D):
    if l.strip(): print("%3d| %s"%(i+1,l[:120]))
