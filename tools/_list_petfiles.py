import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(p)
names=[pp.entry_name(e) for e in pk['entries']]
print('总条目', len(names))
for n in names:
    low=n.lower()
    if ('pet' in low or 'race' in low) and low.endswith('.xml'):
        print(n)
