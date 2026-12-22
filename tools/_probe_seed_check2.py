import sys, zlib, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
data = open(pack,'rb').read()
ds = 544 + 999776
off, csize, usize, seed = 46350862, 2490, 21432, 1234567
chunk = data[ds+off: ds+off+csize]
print('相对偏移切片长度', len(chunk))
try:
    raw = zlib.decompress(pp.mt_crypt(chunk, seed))
    print('解压', len(raw), hashlib.sha256(raw).hexdigest())
    disk = open(r'D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml','rb').read()
    print('磁盘', len(disk), hashlib.sha256(disk).hexdigest())
    print('一致:', raw == disk, ' 含 x="1000" 次数:', raw.count(b'x="1000"'))
except Exception as ex:
    print('FAIL', ex)
