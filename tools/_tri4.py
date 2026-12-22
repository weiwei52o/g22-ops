import os,struct,zlib
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"
HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len); f.close()
data_start=HL+list_len
idx={}; p=0
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    s,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); idx[nm.lower()]=(o,cs,us); p+=64
raw=open(PACK,"rb").read()
def decode(b):
    if b[:2] in (b"\xff\xfe",b"\xfe\xff"): return b.decode("utf-16","replace")
    if len(b)>8 and b.count(b"\x00") > len(b)*0.25: return b.decode("utf-16-le","replace")
    return b.decode("utf-8-sig","replace")
def norm(b):
    t=decode(b); return "\n".join(x.rstrip() for x in t.replace("\r\n","\n").split("\n") if x.strip())
def pk(key):
    k=key.lower()
    if k not in idx: return None
    o,cs,us=idx[k]; blob=raw[data_start+o:data_start+o+cs]
    if cs<us:
        try: blob=zlib.decompress(blob)
        except Exception: pass
    return norm(blob)
def ft(p): return norm(open(p,"rb").read()) if os.path.isfile(p) else None
SRV=r"D:\g22\_newshop\server\GameServer64_ch1\data"
CLI=r"D:\MabinogiPotato\data"
targets=["local\\xml\\itemdb.china.txt","local\\xml\\skillleveldescription.china.txt",
 "db\\pet\\petracedesc.xml","db\\pet\\petskilltable.xml","db\\pet\\petgenerationtable.xml",
 "db\\urls.xml","db\\serverlist.xml"]
print("%-44s %-6s %-9s %-9s %-9s"%("条目","pack","pack=srv","pack=data","data=srv"))
for t in targets:
    P=pk(t); D=ft(os.path.join(CLI,t)); S=ft(os.path.join(SRV,t))
    def eq(x,y): return "-" if (x is None or y is None) else ("SAME" if x==y else "DIFF")
    print("%-44s %-6s %-9s %-9s %-9s"%(t,"Y" if P else "N",eq(P,S),eq(P,D),eq(D,S)))
    if P and D and P!=D:
        pl=P.split("\n"); dl=D.split("\n"); print("      pack %d 行 / data %d 行"%(len(pl),len(dl)))
        for i in range(min(len(pl),len(dl))):
            if pl[i]!=dl[i]:
                print("        #%d pack: %s"%(i+1,pl[i][:110])); print("        #%d data: %s"%(i+1,dl[i][:110])); break
