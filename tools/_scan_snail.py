import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
targets = ['蜗牛', '刺猬']
found = {}
for e in pk['entries']:
    n = pp.entry_name(e)
    try:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    except Exception:
        continue
    for t in targets:
        if t.encode('utf-8') in raw or t.encode('utf-16') in raw:
            found.setdefault(t, []).append(n)
for t, names in found.items():
    print(t, len(names))
    print('\n'.join([x for x in names if 'pet' in x.lower() or 'race' in x.lower()][:10]) or names[:10])
