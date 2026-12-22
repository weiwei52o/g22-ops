# -*- coding: utf-8 -*-
import struct, zlib, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HEADER_LEN = 544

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
targets = ['local\\xml\\itemdb.china.txt', 'db\\itemdb.xml', 'local\\xml\\itemdb.xml']
names = {}
for e in ents:
    n = e[0].replace('/', '\\').lower()
    for t in targets:
        if n == t.lower():
            names.setdefault(t, []).append(e)
print({k: [x[0] for x in v] for k, v in names.items()})

def read(e):
    name, seed, off, csize, usize, flag = e
    with open(PACK, 'rb') as fh:
        fh.seek(data_start + off)
        raw = fh.read(csize)
    for mode in ('crypt', 'plain'):
        try:
            b = mt_crypt(raw, seed) if mode == 'crypt' else raw
            return zlib.decompress(b)
        except Exception:
            continue
    return None

# dump client itemdb
for t in ['db\\itemdb.xml', 'local\\xml\\itemdb.xml']:
    for e in names.get(t, []):
        blob = read(e)
        if blob:
            out = r'D:\G22_DIAG\_pack_' + t.replace('\\', '_')
            open(out, 'wb').write(blob)
            print('dumped', t, len(blob), '->', out)