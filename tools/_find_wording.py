import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
print('entries', len(pk['entries']))
keys=['获奖记录','神启']
for e in pk['entries']:
    name=pp.entry_name(e)
    if not name.lower().endswith(('.txt','.xml')):
        continue
    try:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    except Exception:
        continue
    hit=[]
    for enc in ('utf-8-sig','utf-16'):
        try:
            t=raw.decode(enc)
        except Exception:
            continue
        for k in keys:
            if k in t:
                hit.append((enc,k,t.count(k)))
        if hit: break
    if hit:
        print(name, len(raw), hit)