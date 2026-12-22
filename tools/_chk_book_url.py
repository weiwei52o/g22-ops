import sys, zlib, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack); data=open(pack,"rb").read(); ds=pk["data_start"]
nm={pp.entry_name(e).lower():e for e in pk["entries"]}
e=nm[r"db\urls.xml"]
raw=zlib.decompress(pp.mt_crypt(data[ds+e["off"]:ds+e["off"]+e["csize"]], e["seed"]))
t=raw.decode("utf-16")
m=re.search(r'BookContentsAddress="([^"]*)"',t)
print("raw_size", len(raw), "csize", e["csize"], "off", e["off"])
print("BookContentsAddress =", m.group(1) if m else "<none>")