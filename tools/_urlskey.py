import struct,zlib,sys
sys.path.insert(0,r"D:\g22\_tools\pack_tools")
import patch_pack as pp
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"; HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len); f.close(); ds=HL+list_len
raw=open(PACK,"rb").read()
p=0; hit=None
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    s,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); p+=64
    if nm.lower()=="db\\urls.xml": hit=(s,o,cs,us)
s,o,cs,us=hit
b=raw[ds+o:ds+o+cs]
try: b=pp.mt_crypt(b,s)
except Exception: pass
t=zlib.decompress(b).decode("utf-16")
import re
for key in ["BookContentsAddress","LogoutCommercialPage"]:
    vals=set(re.findall(key+r'="([^"]*)"',t))
    print("pack ",key,"=",vals)
d=open(r"D:\MabinogiPotato\data\db\urls.xml","rb").read().decode("utf-16")
for key in ["BookContentsAddress","LogoutCommercialPage"]:
    vals=set(re.findall(key+r'="([^"]*)"',d))
    print("data ",key,"=",vals)
