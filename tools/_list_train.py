import struct, zlib
PACK=r"D:\MabinogiPotato\package\470_SQ.pack"
SEED_XOR=0xA9C36DE1
class MT:
    def __init__(s,seed):
        s.mt=[0]*624; s.idx=624; s.mt[0]=seed&0xFFFFFFFF
        for i in range(1,624): s.mt[i]=(1812433253*(s.mt[i-1]^(s.mt[i-1]>>30))+i)&0xFFFFFFFF
    def gen(s):
        if s.idx>=624:
            for i in range(624):
                y=(s.mt[i]&0x80000000)|(s.mt[(i+1)%624]&0x7FFFFFFF)
                s.mt[i]=s.mt[(i+397)%624]^(y>>1)^(0x9908B0DF if y&1 else 0)
            s.idx=0
        y=s.mt[s.idx]; s.idx+=1
        y^=y>>11; y^=(y<<7)&0x9D2C5680; y^=(y<<15)&0xEFC60000; y^=y>>18
        return y&0xFFFFFFFF
def xor(data,seed):
    mt=MT(((seed<<7)^SEED_XOR)&0xFFFFFFFF); o=bytearray(len(data))
    for i,b in enumerate(data): o[i]=b^(mt.gen()&0xFF)
    return bytes(o)
buf=bytearray(open(PACK,"rb").read())
idxSize=struct.unpack_from("<I",buf,516)[0]; ds=544+idxSize
i=544; idx={}
while i+65<=544+idxSize:
    t=buf[i]
    if t<4: ln=16*(t+1); ns=i+1; nl=ln-1
    elif t==4: ln=96; ns=i+1; nl=95
    else: n7=struct.unpack_from("<H",buf,i+1)[0]; ln=n7+5; ns=i+5; nl=n7
    name=bytes(buf[ns:ns+nl]).split(b"\x00")[0].decode("latin-1")
    hp=i+ln; seed,zero,off,cs,us,isc=struct.unpack_from("<IIIIII",buf,hp)
    idx[name.lower()]=dict(seed=seed,off=off,cs=cs,us=us,isc=isc); i+=ln+64
def read(e):
    raw=bytes(buf[ds+e["off"]:ds+e["off"]+e["cs"]])
    return zlib.decompress(xor(raw,e["seed"]),15) if e["isc"] else (xor(raw,e["seed"]) if e["seed"] else raw)
print("--- 名字含 train / exp / talent 的 db 条目 ---")
for n in sorted(idx):
    if n.startswith("db\\") and ("train" in n or "talent" in n):
        print("  %-52s us=%d"%(n,idx[n]["us"]))
print()
for n in ["db\\apskilltrain.xml"]:
    e=idx.get(n)
    if e:
        d=read(e)
        print("=== %s (%d B) ==="%(n,len(d)), d[:1200].decode("utf-16-le","replace") if d[:2]==b"\xff\xfe" else d[:1200].decode("utf-8","replace"))
