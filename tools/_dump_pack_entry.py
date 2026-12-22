# -*- coding: utf-8 -*-
import struct, zlib, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

HEADER_LEN = 544
pack = sys.argv[1]
target = sys.argv[2].lower()
out = sys.argv[3]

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
            size = 0x10 * (nt + 1); raw_name = lb[p:p + size - 1]; p += size - 1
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
        ents.append((name, seed, off, csize, usize, flag))
    return data_start, ents

ds, ents = parse(pack)
hit = [e for e in ents if e[0].replace('/', '\\').lower() == target]
print('hit', len(hit))
if not hit:
    sys.exit(1)
name, seed, off, csize, usize, flag = hit[0]
print('entry', name, 'seed', seed, 'off', off, 'csize', csize, 'usize', usize, 'flag', flag)
with open(pack, 'rb') as fh:
    fh.seek(ds + off); raw = fh.read(csize)
blob = None
for mode in ('crypt', 'plain'):
    try:
        b = mt_crypt(raw, seed) if mode == 'crypt' else raw
        blob = zlib.decompress(b)
        print('ok', mode, '->', len(blob))
        break
    except Exception as e:
        print('fail', mode, e)
if blob is None:
    sys.exit(2)
open(out, 'wb').write(blob)
print('written', out)
txt = blob.decode('utf-8', 'replace')
for i, l in enumerate(txt.split('\n')):
    if '点卷礼箱' in l or '计入赞助' in l or 'sqq' in l:
        print(i + 1, l.strip()[:160])