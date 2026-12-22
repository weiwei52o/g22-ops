# -*- coding: utf-8 -*-
import struct, zlib, sys, glob, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

HEADER_LEN = 544
PACKS = glob.glob(r'D:\MabinogiPotato\package\*.pack') + glob.glob(r'D:\MabinogiPotato\package\*.pack1')

def parse(path):
    f = open(path, 'rb')
    hdr = f.read(HEADER_LEN)
    if len(hdr) < HEADER_LEN:
        f.close(); return None, None
    sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
    if sig != b'MABI':
        f.close(); return None, None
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
            raise SystemExit('bad nt %r in %s' % (nt, path))
        name = raw_name.split(b'\0')[0].decode('utf-8', 'replace')
        seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
        p += 24 + 40
        ents.append((name, seed, off, csize, usize, flag))
    return data_start, ents

print('PACKS:', len(PACKS))
sys.stdout.flush()
for pk in PACKS:
    try:
        ds, ents = parse(pk)
    except Exception as e:
        print('ERR', os.path.basename(pk), e); continue
    if ents is None:
        continue
    hits = [(e[0], e) for e in ents if 'itemdb' in e[0].lower() and ('china' in e[0].lower() or e[0].lower().endswith('itemdb.xml'))]
    print('---', os.path.basename(pk), 'entries', len(ents))
    for nm, e in hits:
        blob = None
        name, seed, off, csize, usize, flag = e
        with open(pk, 'rb') as fh:
            fh.seek(ds + off); raw = fh.read(csize)
        for mode in ('crypt', 'plain'):
            try:
                b = mt_crypt(raw, seed) if mode == 'crypt' else raw
                blob = zlib.decompress(b); break
            except Exception:
                continue
        tag = 'nodata'
        if blob:
            t = blob.decode('utf-8', 'replace')
            tag = ('含1000点卷礼箱' if '1000 点卷礼箱' in t or '1000点卷礼箱' in t else 'no-1000') + ' size=%d' % len(blob)
        print('   ', nm, tag)