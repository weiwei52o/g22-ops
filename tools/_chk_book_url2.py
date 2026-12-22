import sys, zlib, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack); data=open(pack,"rb").read(); ds=pk["data_start"]
nm={pp.entry_name(e).lower():e for e in pk["entries"]}
e=nm[r"db\urls.xml"]
raw=zlib.decompress(pp.mt_crypt(data[ds+e["off"]:ds+e["off"]+e["csize"]], e["seed"]))
t=raw.decode("utf-16")
for m in re.finditer(r'BookContentsAddress="([^"]*)"', t):
    print("book ->", m.group(1))
print("--- 所有 http:// 值（去重前 25 个）---")
seen=[]
for m in re.finditer(r'="(http://[^"]*)"', t):
    v=m.group(1)
    if v not in seen: seen.append(v)
for v in seen[:25]: print(" ", v)
print("--- 含 192.168 / 8080 的 ---")
for v in seen:
    if "192.168" in v or ":8080" in v: print(" !!", v)