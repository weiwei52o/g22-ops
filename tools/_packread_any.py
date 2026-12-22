# -*- coding: utf-8 -*-
import struct, zlib, hashlib, sys, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

PACKS = [
    r'D:\MabinogiPotato\package\470_SQ.pack',
    r'D:\MabinogiPotato\package\gfx2_SQ.pack',
]
HEADER_LEN = 544
TARGETS = [
    'local\\xml\\itemdb.china.txt',
    'local\\script\\npc.china.txt',
    'local\\xml\\skillleveldescription.china.txt',
    'local\\xml\\n pcinfo.china.txt'.replace(' ', ''),
    'local\\xml\\n pcinfo.china.txt'.replace(' ', ''),
]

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

def read_one(path, data_start, ent):
    name, seed, off, csize, usize, flag = ent
    with open(path, 'rb') as fh:
        fh.seek(data_start + off)
        raw = fh.read(csize)
    for attempt in ('crypt', 'plain'):
        try:
            blob = mt_crypt(raw, seed) if attempt == 'crypt' else raw
            return zlib.decompress(blob)
        except Exception:
            continue
    return None

def sha(b):
    return hashlib.sha256(b).hexdigest()[:16].upper()

for pk in PACKS:
    if not os.path.exists(pk):
        print('MISS', pk); continue
    ds, ents = parse(pk)
    print('=' * 70)
    print(os.path.basename(pk), 'entries=', len(ents))
    low = {e[0].lower().replace('/', '\\'): e for e in ents}
    for t in TARGETS:
        if t in low:
            e = low[t]
            c = read_one(pk, ds, e)
            if c is None:
                print('  %-44s 解压失败 usize=%d' % (t, e[4]))
            else:
                print('  %-44s %10d B  %s' % (t, len(c), sha(c)))
