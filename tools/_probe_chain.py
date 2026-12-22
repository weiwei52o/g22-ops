import sys, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
d=open(r"D:\G22_PROJECT_MEMORY\_backups\20261203_194932\orig_entry_payload.bin","rb").read()
for seed in [240822]:
    try:
        raw = pp.mt_crypt(d, seed)
        out = zlib.decompress(raw)
        print("seed",seed,"解出",len(out),"字节 ->", out[:40])
    except Exception as e:
        print("seed",seed,"fail",type(e).__name__,str(e)[:80])
