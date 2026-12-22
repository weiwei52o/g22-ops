import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data = open(pack,'rb').read(); ds = pk['data_start']
tgt = sys.argv[1].lower()
for e in pk['entries']:
    if pp.entry_name(e).lower() == tgt:
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        txt = raw.decode('utf-16')
        print(raw[:2], len(raw), 'bytes')
        print(txt)
        break
else:
    print('没找到', tgt)
