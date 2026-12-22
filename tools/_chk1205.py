import os,struct,sys
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"; HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len); f.close()
idx={}; p=0
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    seed,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); idx[nm.lower()]=(seed,o,cs,us,nm); p+=64
print("%-58s %10s %10s"%("条目","csize","usize"))
for kw in ["gui_shiningcoin_popup","urls.xml","serverlist.xml","gui_miniportrait_card_pet_unknown"]:
    hits=[v for k,v in idx.items() if kw in k]
    if not hits: print(kw,"-> 未找到")
    for seed,o,cs,us,nm in hits:
        print("%-58s %10d %10d"%(nm,cs,us))
# data 里手工改过的 dds 与 pack 对比
print("\n=== data 中 12/5 之后手工改的文件，在 pack 里的状况 ===")
import datetime
for root,dirs,files in os.walk(r"D:\MabinogiPotato\data"):
    for fn in files:
        fp=os.path.join(root,fn)
        mt=datetime.datetime.fromtimestamp(os.path.getmtime(fp))
        if mt >= datetime.datetime(2026,12,5,12,0) and not fn.endswith(".bak_" ) and ".bak_" not in fn:
            rel=os.path.relpath(fp,r"D:\MabinogiPotato\data").lower()
            if rel in idx:
                seed,o,cs,us,nm=idx[rel]
                sz=os.path.getsize(fp)
                flag="一致" if sz==us else "**不一致**"
                print("  %-52s data=%9d pack=%9d %s"%(rel,sz,us,flag))
            else:
                print("  %-52s data=%9d pack= 不存在"%(rel,os.path.getsize(fp)))
