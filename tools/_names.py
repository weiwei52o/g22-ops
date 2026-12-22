import struct
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"
HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len); f.close()
p=0; names=[]
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3:
        size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4:
        name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4
        name=lb[p:p+size]; p+=size
    names.append(name.split(b"\0")[0].decode("utf-8","replace"))
    p+=64
print("总条目",len(names))
for kw in ["itemdb","skilllevel","petracedesc","petskill","petgeneration","urls.xml","serverlist"]:
    hit=[n for n in names if kw in n.lower()]
    print(kw,"->",hit[:4])
print("\n前5个名字:",names[:5])
