import struct, zlib, sys, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
with open(pack,'rb') as f:
    data=f.read()
pk = pp.read_pack(pack)
entries = pk['entries'] if isinstance(pk, dict) else pk
hits=[e for e in entries if 'newcharacter2renewal' in str(e.get('name',''))]
print('命中条目:', [(e['name'], e['off'], e['csize'], e['usize'], e['seed']) for e in hits])
for e in hits:
    blob = pp.mt_crypt(data[e['off']:e['off']+e['csize']], e['seed'])
    raw = zlib.decompress(blob)
    print('解压:', len(raw), hashlib.sha256(raw).hexdigest())
    disk = open(r'D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml','rb').read()
    print('磁盘:', len(disk), hashlib.sha256(disk).hexdigest(), ' 一致:', raw==disk)
    print('含 x="1000" 次数:', raw.count(b'x="1000"'))
