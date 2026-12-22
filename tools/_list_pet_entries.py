import sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack)
names = [pp.entry_name(e) for e in pk['entries']]
print('--- local\\xml 下含 race ---')
print('\n'.join([n for n in names if n.lower().startswith('local\\xml') and 'race' in n.lower()]))
print('--- 全部 pet*.xml / pet*.txt ---')
print('\n'.join([n for n in names if 'pet' in n.lower() and n.lower().endswith(('.xml','.txt'))]))
