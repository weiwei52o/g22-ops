# -*- coding: utf-8 -*-
"""只读：从 470_SQ.pack 取出 db\skill\skillinfo.xml 明文，落盘备查。不改包。"""
import struct, zlib, sys, os

PACK = r"D:\MabinogiPotato\package\470_SQ.pack"
SEED_XOR = 0xA9C36DE1

class MT19937:
    def __init__(self, seed):
        self.mt=[0]*624; self.idx=624; self.mt[0]=seed & 0xFFFFFFFF
        for i in range(1,624):
            self.mt[i]=(1812433253*(self.mt[i-1]^(self.mt[i-1]>>30))+i)&0xFFFFFFFF
    def gen(self):
        if self.idx>=624:
            for i in range(624):
                y=(self.mt[i]&0x80000000)|(self.mt[(i+1)%624]&0x7FFFFFFF)
                self.mt[i]=self.mt[(i+397)%624]^(y>>1)^(0x9908B0DF if y&1 else 0)
            self.idx=0
        y=self.mt[self.idx]; self.idx+=1
        y^=y>>11; y^=(y<<7)&0x9D2C5680; y^=(y<<15)&0xEFC60000; y^=y>>18
        return y&0xFFFFFFFF

def xor_stream(data, seed):
    mt=MT19937(((seed<<7)^SEED_XOR)&0xFFFFFFFF)
    out=bytearray(len(data))
    for i,b in enumerate(data): out[i]=b^(mt.gen()&0xFF)
    return bytes(out)

def parse_index(buf):
    idxSize=struct.unpack_from("<I",buf,516)[0]
    i=544; res={}
    while i+65<=544+idxSize:
        t=buf[i]
        if t<4: ln=16*(t+1); ns=i+1; nl=ln-1
        elif t==4: ln=96; ns=i+1; nl=95
        else:
            n7=struct.unpack_from("<H",buf,i+1)[0]; ln=n7+5; ns=i+5; nl=n7
        name=bytes(buf[ns:ns+nl]).split(b"\x00")[0].decode("latin-1")
        hp=i+ln
        seed,zero,off,cs,us,isc=struct.unpack_from("<IIIIII",buf,hp)
        res[name.lower()]=dict(hp=hp,seed=seed,zero=zero,off=off,cs=cs,us=us,isc=isc)
        i+=ln+64
    return res

def read_entry(buf, data_start, e):
    raw=bytes(buf[data_start+e["off"]:data_start+e["off"]+e["cs"]])
    if e["isc"]: return zlib.decompress(xor_stream(raw,e["seed"]),15)
    return xor_stream(raw,e["seed"]) if e["seed"] else raw

buf=bytearray(open(PACK,"rb").read())
idxSize=struct.unpack_from("<I",buf,516)[0]
data_start=544+idxSize
print("pack=%d B  idxSize=%d  data_start=%d  条目数=%d"%(len(buf),idxSize,data_start,len(parse_index(buf))))
idx=parse_index(buf)

targets=[n for n in idx if n.endswith("skillinfo.xml") or n.endswith("skillleveldescription.xml") or "skill" in n]
print("--- 含 skill 的条目 ---")
for n in sorted(targets):
    e=idx[n]
    print("  %-46s off=%d cs=%d us=%d"%(n,e["off"],e["cs"],e["us"]))

for name in ["db\\skill\\skillinfo.xml","db\\skill\\skillleveldescription.xml"]:
    e=idx.get(name.lower())
    if not e: print("!! 无",name); continue
    data=read_entry(buf,data_start,e)
    out=r"D:\g22\_tools\_skilldump_"+os.path.basename(name)
    open(out,"wb").write(data)
    print("\n=== %s 解出 %d B -> %s"%(name,len(data),out))
    txt=data.decode("utf-16-le","replace") if data[:2]==b"\xff\xfe" or True else data.decode("utf-8","replace")
    if data[:2]==b"\xff\xfe": txt=data[2:].decode("utf-16-le","replace")
    for k in ["Training","TrainCondition","Condition","MaxLevel","SkillID=\"20002\""]:
        print("   %-22s = %d"%(k,txt.count(k)))
    print("   头部:",txt[:300].replace("\r"," ").replace("\n"," "))
