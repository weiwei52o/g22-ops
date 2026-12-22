import struct, zlib, sys
sys.path.insert(0,r"D:\Tools")
import mabi_pack as mp
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
f=open(pack,"rb"); f.read(512); lst=f.read(32); lsum,lh,blank,dsize=struct.unpack("<IIII",lst[:16])
data_start=544+lh
print("lh=",lh,"data_start=",data_start)
# 假设：ITEM_INFO 位于 153326
f.seek(data_start+45752438); raw=f.read(515); f.close()
try:
    out=zlib.decompress(mp.decrypt(raw,240822),15)
    print("DECOMP OK len=",len(out)); print(out[:300])
except Exception as e:
    print("FAIL",e)