import os,struct,zlib,re,sys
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
    seed,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); idx[nm.lower()]=(seed,o,cs,us,nm); p+=64
def pk(k):
    k=k.lower()
    if k not in idx: return None
    seed,o,cs,us,nm=idx[k]
    b=raw[ds+o:ds+o+cs]
    try: b=pp.mt_crypt(b,seed)
    except Exception: pass
    try: return zlib.decompress(b)
    except Exception: return b
def dec(b):
    if b[:2] in (b"\xff\xfe",b"\xfe\xff"): return b.decode("utf-16","replace")
    if len(b)>8 and b.count(b"\x00")>len(b)*0.25: return b.decode("utf-16-le","replace")
    return b.decode("utf-8-sig","replace")
print("=== 签到/活动表里的 _LT 引用 ===")
for k in ["db\\basiceventlist.xml","db\\newattendance2017desc.xml","db\\attendance.xml"]:
    b=pk(k)
    if not b: print(k,"无此条目"); continue
    t=dec(b)
    refs=re.findall(r"_LT\[[^\]]+\]",t)
    print("%-40s 长度=%d  _LT引用=%d %s"%(k,len(t),len(refs),sorted(set(refs))[:4]))
print("\n=== pack 内含 layout 的条目 ===")
for k,v in idx.items():
    if "layout" in k and k.endswith(".xml") and "\\layout2\\" not in k: print("  ",v[4])
print("\n=== 语言表条目清单（local\\xml）前 30 ===")
lx=[v[4] for k,v in idx.items() if k.startswith("local\\xml\\")]
print("  共",len(lx))
for n in sorted(lx)[:30]: print("   ",n)
