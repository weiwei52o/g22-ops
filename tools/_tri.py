import os,struct,hashlib
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"
raw=open(PACK,"rb").read()
count,list_len,blank,data_len=struct.unpack("<iiIi",raw[512:528])
data_start=1000320
ents=[]
off=528
for i in range(count):
    p=raw[off:off+300]
    nlen=struct.unpack("<i",p[0:4])[0]
    name=p[4:4+nlen].decode("utf-8","replace")
    o,c,u=struct.unpack("<iii",p[4+((nlen+3)//4)*4:4+((nlen+3)//4)*4+12])
    ents.append((name,o,c,u))
    off+=4+((nlen+3)//4)*4+12
d={n:(o,c,u) for n,o,c,u in ents}
def norm(b):
    if b[:2] in (b"\xff\xfe",b"\xfe\xff"): t=b.decode("utf-16","replace")
    else: t=b.decode("utf-8-sig","replace")
    return "\n".join(l.rstrip() for l in t.replace("\r\n","\n").split("\n") if l.strip())
targets=["local/xml/ItemDB.china.txt","local/xml/SkillLevelDescription.china.txt",
         "db/pet/PetRaceDesc.xml","db/pet/PetSkillTable.xml","db/pet/PetGenerationTable.xml","db/urls.xml"]
srv=r"D:\g22\_newshop\server\GameServer64_ch1\data"
for t in targets:
    key=t.lower()
    if key not in d:
        # 尝试变体
        cand=[k for k in d if k.endswith(os.path.basename(key).lower())]
        print(t,"pack内未找到; 相近:",cand[:3]); continue
    o,c,u=d[key]
    pb=raw[data_start+o:data_start+o+c]
    import zlib
    try: dec=zlib.decompress(pb)
    except Exception: dec=pb
    pn=norm(dec)
    # data
    dp=os.path.join(r"D:\MabinogiPotato",t.replace("/",os.sep))
    dn=norm(open(dp,"rb").read()) if os.path.isfile(dp) else None
    print("%-45s pack解出=%10d  与data一致=%s" % (t,len(pn),("N/A" if dn is None else (pn==dn))))
