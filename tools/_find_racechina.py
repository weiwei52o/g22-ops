import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data = open(pack,'rb').read(); ds = pk['data_start']
names = [pp.entry_name(e) for e in pk['entries']]
cands = [n for n in names if n.lower().endswith('.txt') and ('race' in n.lower() or 'pet' in n.lower())]
print('\n'.join(cands[:40]))
print('总数', len(cands))
