import sys, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
for e in pk["entries"]:
    n=entry_name(e)
    if re.search(r"train|exp", n, re.I) and "cutscene" not in n.lower():
        print(f'{e["usize"]:>9} {n}')
