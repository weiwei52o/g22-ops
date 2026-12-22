import struct, zlib, sys
sys.path.insert(0,r"D:\Tools")
import mabi_pack as mp
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
f=open(pack,"rb"); f.read(512); lst=f.read(32); lsum,lh,blank,dsize=struct.unpack("<IIII",lst[:16])
data_start=544+lh; f.seek(512); d=f.read(lh)
f.seek(0)
blob=open(pack,"rb").read()
print("dsize=",dsize,"len=",len(blob))
hits=0
for p in range(153280,153420):
    seed,zero,off,cs,us,isc=struct.unpack("<IIIIII",d[p:p+24])
    if zero!=0 or isc not in (0,1) or cs==0 or us==0 or cs>2_000_000 or us>5_000_000: continue
    if data_start+off+cs>len(blob): continue
    raw=blob[data_start+off:data_start+off+cs]
    for sd in (seed,240822):
        try:
            out=zlib.decompress(mp.decrypt(raw,sd),15)
            if out[:1]==b"<":
                print("HIT p=%d seed=%d used=%d off=%d cs=%d us=%d isc=%d len(out)=%d"%(p,seed,sd,off,cs,us,isc,len(out)))
                print(out[:200].decode("utf-8","replace"))
                hits+=1
                break
        except Exception: pass
print("hits",hits)