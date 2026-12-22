import sys, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
for e in pk["entries"]:
    n=entry_name(e)
    if re.search(r"skill", n, re.I) and not n.lower().endswith(".xml"):
        print(f'{e["usize"]:>9} {n}')
