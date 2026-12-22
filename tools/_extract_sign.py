import sys, struct, zlib, os, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN=544
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
f=open(pack,"rb"); hdr=f.read(HEADER_LEN)
sig,fmt,packver,fcount,ft1,ft2=struct.unpack_from("<4siiiqQ",hdr,0)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
lb=f.read(list_len)
p=0; ents=[]
for i in range(count):
    nt=lb[p]; p+=1
    if nt<=3:
        size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4:
        name=lb[p:p+0x5F]; p+=0x5F
    elif nt==5:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    else: break
    rec=p
    seed,zero,off,csize,usize,flag=struct.unpack_from("<IIIIII",lb,rec)
    p+=64
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    ents.append((nm,seed,off,csize,usize,flag))

def get(nm,seed,off,csize,usize,flag):
    f.seek(HEADER_LEN+list_len+off); raw=f.read(csize)
    if flag==0: return raw
    try: return zlib.decompress(pp.mt_crypt(raw,seed))
    except Exception: return zlib.decompress(raw)

targets=["eventpopupbutton","smartgameinfo","newattendance2017","attendance"]
for nm,seed,off,csize,usize,flag in ents:
    low=nm.lower()
    if any(t in low for t in targets) and low.endswith(".xml"):
        try:
            d=get(nm,seed,off,csize,usize,flag)
            t=d.decode("utf-16-le","replace")
            if "\x00" in t[:200]: t=d.decode("utf-8","replace")
            print(f"\n===== {nm}  ({csize}/{usize}) =====")
            if "eventpopupbutton" in low:
                print("  含NewAttendance2017:", "NewAttendance2017" in t, " 含G22Wingheart:", "G22Wingheart" in t, " 含签到:", "签到" in t)
            if "smartgameinfo" in low:
                for mm in re.finditer(r'(?:URL|Url|url)[^>]{0,160}', t):
                    s=mm.group(0)
                    if "http" in s or "youyou" in s or "shop" in s: print("  ", s[:200])
            if "newattendance2017" in low:
                print("  首 300:", t[:300].replace("\r","").replace("\n"," | "))
        except Exception as e:
            print(nm,"ERR",e)
f.close()
