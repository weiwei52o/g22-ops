import sys, zlib, re, os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
packs=[
 r"D:\MabinogiPotato\package\470_SQ.pack.bak_1204_petname",
 r"D:\MabinogiPotato\package\470_SQ.pack.bak_1534",
 r"D:\MabinogiPotato\package\470_SQ.pack.bak_urls_20261205_201017",
 r"D:\MabinogiPotato\package\470_SQ.pack.bak_limited_20261205_202431",
 r"D:\MabinogiPotato\package\470_SQ.pack",
]
for p in packs:
    try:
        pk=pp.read_pack(p); data=open(p,"rb").read(); ds=pk["data_start"]
        nm={pp.entry_name(e).lower():e for e in pk["entries"]}
        e=nm.get(r"db\urls.xml")
        if not e:
            print(os.path.basename(p), "-> no db\\urls.xml"); continue
        raw=zlib.decompress(pp.mt_crypt(data[ds+e["off"]:ds+e["off"]+e["csize"]], e["seed"]))
        t=raw.decode("utf-16")
        vals=set(re.findall(r'BookContentsAddress="([^"]*)"', t))
        print(os.path.basename(p), "| raw", len(raw), "| csize", e["csize"], "| book", sorted(vals))
    except Exception as ex:
        print(os.path.basename(p), "ERR", ex)