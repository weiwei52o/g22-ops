import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
for e in pk['entries']:
    n = pp.entry_name(e)
    if not n.lower().endswith('.xml'): continue
    try:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        t = raw.decode('utf-16' if raw[:2]==b'\xff\xfe' else 'utf-8-sig', errors='ignore')
    except Exception:
        continue
    if 'pet_new' in t or 'new_pet' in t:
        print('HIT', n, len(raw), 'pet_new', t.count('pet_new'), 'new_pet', t.count('new_pet'))
