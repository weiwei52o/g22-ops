import sys, zlib, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack)
data = open(pack,'rb').read()
ds = pk['data_start']
name = r'db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml'
for e in pk['entries']:
    if pp.entry_name(e).lower() == name.lower():
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        h1 = hashlib.sha256(raw).hexdigest()
        disk = open(r'D:\g22\_unpack\client\470_SQ\db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml','rb').read()
        h2 = hashlib.sha256(disk).hexdigest()
        print('包内', len(raw), h1)
        print('解包', len(disk), h2)
        print('一致:', raw == disk)
        print('条目: off', e['off'], 'csize', e['csize'], 'usize', e['usize'], 'seed', e['seed'])
        open(r'D:\g22\_tools\_appearancechangeframe_now.xml','wb').write(raw)
        break
