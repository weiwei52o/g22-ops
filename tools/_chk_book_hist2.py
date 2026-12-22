import sys, zlib, re, os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
cands=[r"D:\g22\_newshop\server\MabiPacker\data.pack"]
for p in cands:
    if not os.path.exists(p): print(p,"missing"); continue
    try:
        pk=pp.read_pack(p); data=open(p,"rb").read(); ds=pk["data_start"]
        nm={pp.entry_name(e).lower():e for e in pk["entries"]}
        e=nm.get(r"db\urls.xml")
        print(os.path.basename(p), "entries", len(pk["entries"]), "has urls", bool(e))
        if e:
            raw=zlib.decompress(pp.mt_crypt(data[ds+e["off"]:ds+e["off"]+e["csize"]], e["seed"]))
            t=raw.decode("utf-16")
            print("  raw",len(raw),"book",sorted(set(re.findall(r'BookContentsAddress="([^"]*)"', t))))
    except Exception as ex:
        print(os.path.basename(p),"ERR",ex)