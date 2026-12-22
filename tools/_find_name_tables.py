import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack)
names = [pp.entry_name(e) for e in pk['entries']]
hits = [n for n in names if 'name' in n.lower() or n.lower().endswith('_string.china.txt')]
print('\n'.join(hits[:50]))
print('---- 含 pet 的 db 条目 ----')
print('\n'.join([n for n in names if 'pet' in n.lower() and '.txt' in n.lower()][:30]))
