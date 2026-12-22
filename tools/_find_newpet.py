import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
hits=[]
for e in pk['entries']:
    n=pp.entry_name(e); low=n.lower()
    if not low.endswith('.xml'): continue
    try: raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    except Exception: continue
    try: txt=raw.decode('utf-16')
    except Exception:
        try: txt=raw.decode('utf-8')
        except Exception: continue
    if 'new_pet' in txt or 'newpet' in txt.lower():
        hits.append(n)
print('命中', len(hits))
for n in hits[:30]: print(n)
