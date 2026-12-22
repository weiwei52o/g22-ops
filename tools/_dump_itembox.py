# -*- coding: utf-8 -*-
import struct, zlib, sys, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HEADER_LEN = 544
TARGET = 'local\\xml\\itemdb.china.txt'

def parse(path):
    f = open(path, 'rb')
    hdr = f.read(HEADER_LEN)
    sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
    list_count, list_len, blank_len, data_len = struct.unpack_from('<iiii', hdr, 512)
    lb = f.read(list_len)
    f.close()
    data_start = HEADER_LEN + list_len
    ents = []
    p = 0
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
            raise SystemExit('bad nt %r' % nt)
        name = raw_name.split(b'\0')[0].decode('utf-8', 'replace')
        seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
        p += 24 + 40
        ents.append((name, seed, off, csize, usize, flag))
    return data_start, ents

data_start, ents = parse(PACK)
hit = [e for e in ents if e[0].replace('/', '\\').lower() == TARGET]
print('entries', len(ents), 'hit', len(hit))
if not hit:
    cands = [e[0] for e in ents if 'itemdb' in e[0].lower()][:10]
    print('candidates', cands)
    sys.exit(1)
name, seed, off, csize, usize, flag = hit[0]
with open(PACK, 'rb') as fh:
    fh.seek(data_start + off)
    raw = fh.read(csize)
blob = None
for mode in ('crypt', 'plain'):
    try:
        b = mt_crypt(raw, seed) if mode == 'crypt' else raw
        blob = zlib.decompress(b)
        print('mode', mode)
        break
    except Exception as e:
        print('fail', mode, e)
if blob is None:
    sys.exit(2)
out = r'D:\G22_DIAG\_pack_itemdb_china.txt'
open(out, 'wb').write(blob)
print('size', len(blob), '->', out)
txt = blob.decode('utf-8', 'replace')
lines = txt.split('\n')
for i, l in enumerate(lines):
    if '点卷礼箱' in l or '点卷礼包' in l or '赞助活动' in l:
        print(i + 1, l.strip()[:200])