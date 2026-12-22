import struct, zlib, sys, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
with open(pack,'rb') as f:
    data = f.read()
print('文件长度:', len(data))
n, ilen, blank, dlen = struct.unpack_from('<4I', data, 512)
print('条目数:', n, '索引长度:', ilen, 'blank:', blank, '数据区长度:', dlen)
print('544+ilen+dlen =', 544+ilen+dlen, ' 与实际差:', len(data)-(544+ilen+dlen))

# 检查所有条目 off+csize 是否都落在数据区内
maxend = 0
cnt = 0
pos = 544
for i in range(n):
    pos += 1  # 名字类型字节
    # 名字长度未知，改用 read_pack 逻辑
    break

pk = pp.read_pack(pack)
entries = pk['entries'] if isinstance(pk, dict) else pk
maxend = max(e['off'] + e['csize'] for e in entries)
print('条目数(读出):', len(entries), ' 最大 off+csize =', maxend, ' 数据区上限 =', 544+ilen+dlen)

target = r'db\layout2\newcharacter\renewal\newcharacter2renewal.xml'
for e in entries:
    nm = e['name'] if isinstance(e['name'], str) else e['name'].decode('utf-8',' replace')
    if nm.lower() == target.lower():
        blob = pp.mt_crypt(data[e['off']:e['off']+e['csize']], e['seed'])
        raw = zlib.decompress(blob)
        print('条目:', nm)
        print('seed=%d off=%d csize=%d usize=%d flag=%d' % (e['seed'], e['off'], e['csize'], e['usize'], e.get('flag',0)))
        print('解压长度:', len(raw), ' sha256:', hashlib.sha256(raw).hexdigest())
        break
