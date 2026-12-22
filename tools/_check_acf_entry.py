import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

for p in (r'D:\MabinogiPotato\package\470_SQ.pack',
          r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'):
    pk = pp.read_pack(p); data = open(p,'rb').read(); ds = pk['data_start']
    for e in pk['entries']:
        if pp.entry_name(e).lower() == r'db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml'.lower():
            raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
            txt = raw.decode('utf-16')
            print(p)
            print('  len', len(raw), ' SelectColorFrame高:', 'height="214"' in txt and 'frame214' or ('214' if 'height="214"' in txt else '未找到214'),
            ' 网格185:', 'height="185"' in txt, ' 网格225:', 'height="225"' in txt,
            ' 试穿在框外:', txt.find('PreviewTitle') > txt.find('</Frame>', txt.find('ChangeImage')))
            i = txt.find('<Frame name="SelectColorFrame"')
            print('  行:', txt[i:i+120])
