import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
for e in pk['entries']:
    n=pp.entry_name(e)
    if not n.lower().endswith(('.xml','.txt')): continue
    try: raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    except Exception: continue
    try: t=raw.decode('utf-8-sig')
    except Exception:
        try: t=raw.decode('utf-16')
        except Exception: continue
    if 'Ranking' in t:
        lines=[l for l in t.split('\n') if 'Ranking' in l]
        print(n, len(lines), [l.strip()[:120] for l in lines[:4]])