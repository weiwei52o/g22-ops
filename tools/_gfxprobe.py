import os,struct
def probe(path):
    f=open(path,"rb"); hdr=f.read(544)
    if len(hdr)<528: print(path,"头太短"); return None
    sig,fmt,ver,cnt,t1,t2=struct.unpack_from("<4siiiqQ",hdr,0)
    count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
    if data_len<0: data_len+=1<<32
    print("%-46s sig=%s fmt=%d ver=%d count=%d list_len=%d file=%d"%(os.path.basename(path),sig,fmt,ver,count,list_len,os.path.getsize(path)))
    return (sig,fmt,count,list_len,data_len)
def find(path, keywords):
    f=open(path,"rb"); hdr=f.read(544)
    sig,fmt,ver,cnt,t1,t2=struct.unpack_from("<4siiiqQ",hdr,0)
    count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
    if data_len<0: data_len+=1<<32
    lb=f.read(list_len); f.close()
    p=0; hits=[]
    for _ in range(count):
        if p>=len(lb): break
        nt=lb[p]; p+=1
        if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
        elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
        elif nt==5:
            size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
        else: break
        nm=name.split(b"\0")[0].decode("utf-8","replace")
        if p+24>len(lb): break
        s,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); p+=64
        for kw in keywords:
            if kw in nm.lower(): hits.append((nm,cs,us))
    return hits
for pk in [r"D:\MabinogiPotato\package\gfx1_SQ.pack", r"D:\MabinogiPotato\package\gfx2_SQ.pack", r"D:\MabinogiPotato\package\material1_SQ.pack"]:
    if not os.path.isfile(pk): print(pk,"不存在"); continue
    probe(pk)
    hits=find(pk,["gui_shiningcoin_popup","gui_miniportrait_card_pet_unknown"])
    for nm,cs,us in hits[:6]: print("    %-60s csize=%d usize=%d"%(nm,cs,us))
