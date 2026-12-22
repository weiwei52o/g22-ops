import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
targets = ['宠物角色', '种族选择', '基本顺序']
hits = 0
for e in pk['entries']:
    n = pp.entry_name(e)
    if not n.lower().endswith('.xml'): continue
    try:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
    except Exception:
        continue
    for enc in ('utf-16', 'utf-16-le', 'utf-8-sig', 'utf-8'):
        try:
            t = raw.decode(enc)
        except Exception:
            continue
        if any(tg in t for tg in targets):
            print('HIT', n, enc, len(raw))
            for tg in targets:
                i = t.find(tg)
                if i >= 0:
                    print('   ', tg, '->', repr(t[max(0, i-80):i+40]))
            hits += 1
            break
print('命中文件数', hits)
