import sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm = {}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = nm.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
for f in [r'db\layout2\newcharacter\changehumanpetpurchaselist.xml', r'db\layout2\newcharacter\humanpetappearanceframe.xml']:
    raw = get(f)
    print('====', f, len(raw) if raw else None)
    if not raw: continue
    t = raw.decode('utf-16' if raw[:2]==b'\xff\xfe' else 'utf-8', errors='ignore')
    print(t[:3000])
