import sys,struct,zlib,re,os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
HEADER_LEN=544

def entries(pack):
    f=open(pack,"rb"); hdr=f.read(HEADER_LEN)
    sig,fmt,packver,fcount,ft1,ft2=struct.unpack_from("<4siiiqQ",hdr,0)
    count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
    if data_len<0: data_len+= 1<<32
    lb=f.read(list_len); p=0; out=[]
    for i in range(count):
        if p>=len(lb): break
        nt=lb[p]; p+=1
        if nt<=3:
            size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
        elif nt==4:
            name=lb[p:p+0x5F]; p+=0x5F
        elif nt==5:
            size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
        else:
            break
        if p+64>len(lb): break
        seed,zero,off,csize,usize,flag=struct.unpack_from("<IIIIII",lb,p); p+=64
        nm=name.split(b"\0")[0].decode("utf-8","replace")
        out.append((nm,seed,off,csize,usize,flag))
    return f,count,list_len,out

def read_entry(f,list_len,e):
    nm,seed,off,csize,usize,flag=e
    f.seek(HEADER_LEN+list_len+off)
    raw=f.read(csize)
    if flag==0:
        return raw
    try:
        return zlib.decompress(pp.mt_crypt(raw,seed))
    except Exception:
        return zlib.decompress(raw)

target="local\\xml\\skillleveldescription.china.txt"
for pack in ["470_SQ.pack","pack20250523.pack1","gfx1_SQ.pack","gfx2_SQ.pack","material1_SQ.pack","zz2k_texture.pack"]:
    path=os.path.join(r"D:\MabinogiPotato\package",pack)
    if not os.path.exists(path): print(pack,"缺失"); continue
    try:
        f,count,list_len,es=entries(path)
    except Exception as ex:
        print(pack,"解析失败",ex); continue
    hits=[e for e in es if e[0].lower()==target]
    print("=== %s 条目=%d 命中=%d"%(pack,count,len(hits)))
    for e in hits:
        print("   ",e)
        try:
            plain=read_entry(f,list_len,e)
            txt=plain.decode("utf-16-le","replace")
            print("    decoded len=%d addcount=%d"%(len(plain),len(re.findall(r"add\(",txt))))
            global_done=True
            for line in txt.splitlines():
                if line.startswith("24264\t"):
                    print("    24264行:",line.strip())
            # 统计 add(34 和 add(25
            print("    add(34 出现:",txt.count("add(34,"),"  add(25 出现:",txt.count("add(25,"))
        except Exception as ex:
            print("    解码失败",ex)
    f.close()
