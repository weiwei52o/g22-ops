# -*- coding: utf-8 -*-
import struct, zlib, hashlib, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

path = r'D:\MabinogiPotato\package\470_SQ.pack'
HEADER_LEN = 544

f = open(path, 'rb')
hdr = f.read(HEADER_LEN)
(sig, fmt, packver, fcount, ft1, ft2) = struct.unpack_from('<4siiiqQ', hdr, 0)
list_count, list_len, blank_len, data_len = struct.unpack_from('<iiii', hdr, 512)
lb = f.read(list_len)
f.close()
data_start = HEADER_LEN + list_len

p = 0
target = None
for _ in range(list_count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1)
        raw_name = lb[p:p + size - 1]; p += size - 1
    elif nt == 4:
        raw_name = lb[p:p + 0x5F]; p += 0x5F
    elif nt == 5:
        size = struct.unpack_from('<I', lb, p)[0]; p += 4
        raw_name = lb[p:p + size]; p += size
    else:
        raise SystemExit('bad nt')
    name = raw_name.split(b'\0')[0].decode('utf-8', 'replace')
    seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
    p += 24 + 40
    if name.lower() == 'local\\xml\\skillleveldescription.china.txt':
        target = (name, seed, off, csize, usize, flag)

print('fmt', fmt, 'target', target)
name, seed, off, csize, usize, flag = target
with open(path, 'rb') as fh:
    fh.seek(data_start + off)
    raw = fh.read(csize)
content = None
for attempt in ('crypt', 'plain'):
    try:
        blob = mt_crypt(raw, seed) if attempt == 'crypt' else raw
        content = zlib.decompress(blob)
        print('解压方式', attempt, '成功')
        break
    except Exception as e:
        print('尝试', attempt, '失败', type(e).__name__)
if content:
    print('大小', len(content), 'SHA', hashlib.sha256(content).hexdigest()[:16].upper())
    t = content.decode('utf-16')
    for l in t.splitlines():
        if l.startswith('42327\t') or l.startswith('19161\t') or l.startswith('25546\t'):
            print(repr(l[:110]))
