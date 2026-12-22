import sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name
pk = read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')
for e in pk['entries']:
    n = entry_name(e)
    ln = n.lower()
    if 'appearanceframe' in ln or 'colorbarframe' in ln or 'appearancechangeframe' in ln or 'newcharacter' in ln and ln.endswith('.xml'):
        print('%-100s %7d' % (n, e['usize']))
