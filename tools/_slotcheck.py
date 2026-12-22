# -*- coding: utf-8 -*-
import struct, zlib, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
HEADER_LEN = 544
f = open(pack, 'rb')
hdr = f.read(HEADER_LEN)
sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
list_count, list_len, blank_len, data_len = struct.unpack_from('<iiii', hdr, 512)
lb = f.read(list_len)
f.close()

p = 0
entries = []
for _ in range(list_count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1); name = lb[p:p + size - 1]; p += size - 1
    elif nt == 4:
        name = lb[p:p + 0x5F]; p += 0x5F
    elif nt == 5:
        sz = struct.unpack_from('<I', lb, p)[0]; p += 4; name = lb[p:p + sz]; p += sz
    else:
        raise SystemExit('bad nt')
    seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
    p += 64
    entries.append(dict(name=name.split(b'\0')[0].decode('utf-8', 'replace'),
                        off=off, csize=csize, usize=usize, seed=seed, flag=flag))

tgt = [e for e in entries if e['name'].lower() == r'local\xml\skillleveldescription.china.txt'][0]
others = sorted([e for e in entries if e['off'] > tgt['off']], key=lambda x: x['off'])
gap = (others[0]['off'] - tgt['off']) if others else None
print('条目 off', tgt['off'], 'csize', tgt['csize'], 'usize', tgt['usize'], 'seed', tgt['seed'], 'flag', tgt['flag'])
print('物理空档', gap, 'B')

newf = r'D:\g22\_tools\SkillLevelDescription_boost.china.txt'
content = open(newf, 'rb').read()
comp = zlib.compress(content, 9)
print('新内容', len(content), 'B，压缩后', len(comp), 'B')
print('塞得进物理槽位:', gap is None or len(comp) <= gap)
print('塞得进原 csize:', len(comp) <= tgt['csize'])
