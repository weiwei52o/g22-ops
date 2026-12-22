import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
for needle in ['DungeonRanking','2902']:
    print('=== search', needle)
    for e in pk['entries']:
        n=pp.entry_name(e)
        if not n.lower().endswith(('.xml','.txt')): continue
        try: raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        except Exception: continue
        for enc in ('utf-8-sig','utf-16'):
            try: t=raw.decode(enc); break
            except Exception: t=None
        if not t: continue
        if needle in t:
            lines=[l for l in t.split('\n') if needle in l]
            print(n, len(lines), [l.strip()[:140] for l in lines[:5]])