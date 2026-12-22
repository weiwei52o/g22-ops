import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
targets = ['生成新的宠物角色', '请创建新的宠物', '种族选择', '基本顺序']
for e in pk['entries']:
    n = pp.entry_name(e)
    if not n.lower().startswith('local\\xml'): continue
    if not n.lower().endswith('.txt'): continue
    try:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        txt = raw.decode('utf-16' if raw[:2]==b'\xff\xfe' else 'utf-8-sig', errors='ignore')
    except Exception:
        continue
    for t in targets:
        if t in txt:
            for ln in txt.split('\n'):
                if t in ln:
                    print(n, '|', repr(ln.strip()[:80]))
