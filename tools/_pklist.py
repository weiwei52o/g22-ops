# -*- coding: utf-8 -*-
import sys, io, re
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
from patch_pack import read_pack, entry_name
pk = read_pack(r"D:\MabinogiPotato\package\470_SQ.pack")
es = pk["entries"]
print("entries", len(es))
pat = re.compile(r"attend|event|notice|banner|check", re.I)
hits=[(entry_name(e), e["usize"], e["csize"]) for e in es if pat.search(entry_name(e))]
print("hits", len(hits))
for n,u,c in hits[:60]:
    print(f"{u:>8} {n}")
