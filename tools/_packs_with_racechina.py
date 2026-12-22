import os, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
base = r'D:\MabinogiPotato\package'
for f in os.listdir(base):
    if not f.lower().endswith(('.pack', '.pack1', '.pack2')): continue
    p = os.path.join(base, f)
    try:
        pk = pp.read_pack(p)
    except Exception as ex:
        print(f, '读失败', ex); continue
    hits = [pp.entry_name(e) for e in pk['entries'] if 'race.china' in pp.entry_name(e).lower()]
    print(f, len(pk['entries']), 'entry | race.china:', hits[:3])
