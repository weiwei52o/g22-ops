import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm = {}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = nm.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
for path in [r'local\xml\layout.china.txt']:
    raw = get(path)
    print(path, len(raw), raw[:4].hex())
    for enc in ('utf-16', 'utf-16-le', 'utf-8-sig'):
        try:
            t = raw.decode(enc)
        except Exception:
            continue
        print(' 解码', enc, '长度', len(t), '含"种族"', t.count('种族'), '含"宠物"', t.count('宠物'))
        for ln in t.split('\n'):
            if '种族' in ln or ('宠物' in ln and '角色' in ln):
                print('   ', repr(ln.strip()[:100]))
        break
