# -*- coding: utf-8 -*-
"""扫描所有客户端的 .txt 条目，找出含『点卷礼箱』的文件（判断文本真正来源）。"""
import struct, zlib, sys, glob, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

HEADER_LEN = 544
PACKS = sorted(glob.glob(r'D:\MabinogiPotato\package\*.pack')) + sorted(glob.glob(r'D:\MabinogiPotato\package\*.pack1'))
NEEDLES = ['1000点卷礼箱', '1000 点卷礼箱', '50点券礼箱', '10点券礼箱']

def parse(path):
    with open(path, 'rb') as f:
        hdr = f.read(HEADER_LEN)
        list_count, list_len, blank, data_len = struct.unpack_from('<iiii', hdr, 512)
        lb = f.read(list_len)
    ds = HEADER_LEN + list_len
    ents, p = [], 0
    for _ in range(list_count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10 * (nt + 1); nm = lb[p:p + size - 1]; p += size - 1
        elif nt == 4:
            nm = lb[p:p + 0x5F]; p += 0x5F
        elif nt == 5:
            size = struct.unpack_from('<I', lb, p)[0]; p += 4
            nm = lb[p:p + size]; p += size
        else:
            return ds, None
        name = nm.split(b'\0')[0].decode('utf-8', 'replace')
        seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
        p += 64
        ents.append((name, seed, off, csize, usize))
    return ds, ents

for pk in PACKS:
    ds, ents = parse(pk)
    if ents is None:
        print('skip', os.path.basename(pk)); continue
    cands = [e for e in ents if e[0].lower().endswith('.txt')]
    print('==', os.path.basename(pk), 'txt条目', len(cands))
    with open(pk, 'rb') as fh:
        for name, seed, off, csize, usize in cands:
            fh.seek(ds + off)
            raw = fh.read(csize)
            blob = None
            for mode in ('crypt', 'plain'):
                try:
                    b = mt_crypt(raw, seed) if mode == 'crypt' else raw
                    blob = zlib.decompress(b); break
                except Exception:
                    continue
            if not blob or len(blob) > 40_000_000:
                continue
            t = blob.decode('utf-8', 'replace')
            hits = [n for n in NEEDLES if n in t]
            if hits:
                print('  HIT', name, len(blob), hits)