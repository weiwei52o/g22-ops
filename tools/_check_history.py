import sys, zlib, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
NAME = r'db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml'.lower()

def info(p):
    if not os.path.exists(p):
        print(p, ' 不存在'); return
    pk = pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
    for e in pk['entries']:
        if pp.entry_name(e).lower()==NAME:
            raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
            t = raw.decode('utf-16')
            import re
            fr = re.search(r'<Frame name="SelectColorFrame"[^>]*height="([^"]+)"', t)
            vb = re.search(r'<ViewBox2 name="SelectColorBox"[^>]*height="([^"]+)"', t)
            print(os.path.basename(p), len(raw),
                  '| SelectColorFrame height=', fr.group(1) if fr else '?',
                  '| SelectColorBox height=', vb and vb.group(1),
                  '| 含PreviewTitle=', 'PreviewTitle' in t)
            i = t.find('name="PreviewTitle"')
            j = t.find('</Frame>', t.find('ChangeImage'))
            print('   Preview 位置在框内?' , i>0 and i < j)
            return

info(r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.orig_20261203_201523')
info(r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.orig_20261203_203042')
info(r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack.orig_20261203_204037')
info(r'D:\MabinogiPotato\package\470_SQ.pack')
info(r'D:\MabinogiPotato\data\db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml'.replace('.xml','.xml'))
