import sys, zlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name, mt_crypt
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
for e in pk["entries"]:
    n = entry_name(e)
    if n.endswith("renewal\\newcharacter2renewal.xml") or n.endswith("appearancechangeframe.xml"):
        t = zlib.decompress(mt_crypt(pk["data"][e["off"]:e["off"]+e["csize"]], e["seed"])).decode("utf-16")
        print("##", n, len(t.encode("utf-16")))
        for l in t.replace("\r\n","\n").split("\n"):
            if "Preview" in l and "__feature" in l or 'name="PreviewButton1"' in l or 'name="PreviewButton3"' in l:
                print("   ", l.strip()[:150])
