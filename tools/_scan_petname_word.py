import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
hits = []
for e in pk['entries']:
    n = pp.entry_name(e)
    if not n.lower().endswith('.txt'): continue
    try:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        txt = raw.decode('utf-16' if raw[:2]==b'\xff\xfe' else 'utf-8', errors='ignore')
    except Exception:
        continue
    for word in ('刺猬', '企鹅'):
        idx = txt.find(word)
        while idx != -1 and len(hits) < 12:
            seg = txt[max(0,idx-60):idx+20].replace('\r','').replace('\n',' | ')
            hits.append((n, word, seg))
            idx = txt.find(word, idx+1)
for h in hits: print(h)
print('命中数', len(hits))
