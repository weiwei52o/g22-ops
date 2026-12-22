import zlib,hashlib,os,sys
sys.path.insert(0,r"D:\g22\_tools\pack_tools")
import patch_pack as pp
d=open(r"D:\MabinogiPotato\data\gfx\gui\gui_shiningCoin_popup.dds","rb").read()
print("data dds: %d B  md5=%s"%(len(d),hashlib.md5(d).hexdigest()))
for lvl in (6,9):
    print("  zlib(%d) 压缩后 = %d B"%(lvl,len(zlib.compress(d,lvl))))
# 从 gfx1 取原始压缩块
PACK=r"D:\MabinogiPotato\package\gfx1_SQ.pack"; HL=544
f=open(PACK,"rb"); hdr=f.read(HL)
count,list_len,blank,data_len=struct.unpack_from("<iiIi",hdr,512)
if data_len<0: data_len+=1<<32
lb=f.read(list_len); f.close(); ds=HL+list_len
p=0; hit=None
for _ in range(count):
    nt=lb[p]; p+=1
    if nt<=3: size=0x10*(nt+1); name=lb[p:p+size-1]; p+=size-1
    elif nt==4: name=lb[p:p+0x5F]; p+=0x5F
    else:
        size=struct.unpack_from("<I",lb,p)[0]; p+=4; name=lb[p:p+size]; p+=size
    nm=name.split(b"\0")[0].decode("utf-8","replace")
    s,z,o,cs,us,fl=struct.unpack_from("<IIIIII",lb,p); p+=64
    if nm.lower()=="gfx\\gui\\gui_shiningcoin_popup.dds": hit=(s,o,cs,us)
print("gfx1 命中:",hit)
s,o,cs,us=hit
g=open(PACK,"rb"); g.seek(ds+o); blob=g.read(cs); g.close()
for name,fn in (("原样zlib",lambda b: zlib.decompress(b)),
                ("mt_crypt+zlib",lambda b: zlib.decompress(pp.mt_crypt(b,s))),
                ("raw deflate",lambda b: zlib.decompressobj(-15).decompress(b)),
                ("mt+raw",lambda b: zlib.decompressobj(-15).decompress(pp.mt_crypt(b,s)))):
    try:
        out=fn(blob)
        print("  %-14s -> %d B  md5=%s  与data一致=%s"%(name,len(out),hashlib.md5(out).hexdigest(),hashlib.md5(out).hexdigest()==hashlib.md5(d).hexdigest()))
    except Exception as e:
        print("  %-14s -> 失败 %s"%(name,type(e).__name__))
