# -*- coding: utf-8 -*-
import sys, zlib, io
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name, mt_crypt

pk = read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')
want = {
    'db\\layout2\\newcharacter\\appearanceframe.xml': r'D:\g22\_tools\_fix_preview_1206\appearanceframe.xml',
    'db\\layout2\\equipmentcollection\\firstlayer\\secondlayer\\appearancechangeframe.xml': None,
}
for e in pk['entries']:
    n = entry_name(e)
    if n in want:
        dec = zlib.decompress(mt_crypt(pk['data'][e['off']:e['off'] + e['csize']], e['seed']))
        out = want[n]
        if out:
            open(out, 'wb').write(dec)
            print('解出', n, '->', out, len(dec))
        t = dec.decode('utf-16')
        lines = t.replace('\r\n', '\n').split('\n')
        print('=====', n, len(lines), '行 =====')
        for i, l in enumerate(lines, 1):
            s = l.strip()
            if not s: continue
            if any(k in s for k in ('AppearanceChange', 'RecommendGoods', 'SelectColor', 'import',
                                    'Preview', 'name="AppearanceFrame"', 'Frame name=')):
                print('%4d %s' % (i, s[:185]))
