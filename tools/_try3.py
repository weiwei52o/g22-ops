import struct, zlib, sys
sys.path.insert(0,r"D:\Tools")
import mabi_pack as mp
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
blob=open(pack,"rb").read()
lsum,lh,blank,dsize=struct.unpack("<IIII",blob[512:528])
data_start=544+lh; d=blob[512:512+lh]
found=[]
for p in range(100000,200000):
    seed,zero,off,cs,us,isc=struct.unpack("<IIIIII",d[p:p+24])
    if zero!=0 or isc not in (0,1) or cs<32 or cs>200000 or us<32 or us>2_000_000: continue
    if off+cs>dsize: continue
    raw=blob[data_start+off:data_start+off+cs]
    try:
        out=zlib.decompress(mp.decrypt(raw,seed),15)
    except Exception: continue
    if out[:1]==b"<":
        found.append((p,seed,off,cs,us,isc,len(out)))
        if len(found)>=6: break
for x in found: print(x)
print("total",len(found))