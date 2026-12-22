# -*- coding: utf-8 -*-
import os, sys, struct, zlib, io
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

def read_index(pack):
    with open(pack, 'rb') as f:
        head = f.read(544)
        count, list_len, blank, data_len = struct.unpack_from('<iiIi', head, 512)
        f.seek(544)
        idx = f.read(list_len)
    entries = {}
    p = 0
    n = len(idx)
    while p < n and len(entries) < count:
        nt = idx[p]
        if nt == 0:
            p += 1
            continue
        p += 1
        if nt <= 3:
            ln = 0x10 * (nt + 1)
            name = idx[p:p+ln].decode('utf-8', 'ignore').rstrip('\x00')
            p += ln
        elif nt == 4:
            ln = 0x5F
            name = idx[p:p+ln].decode('utf-8', 'ignore').rstrip('\x00')
            p += ln
        elif nt == 5:
            ln = struct.unpack_from('<I', idx, p)[0]
            p += 4
            name = idx[p:p+ln].decode('utf-8', 'ignore').rstrip('\x00')
            p += ln
        else:
            break
        seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', idx, p)
        p += 64
        entries[name] = (seed, off, csize, usize, flag)
    return entries, data_len

def extract(pack, e):
    seed, off, csize, usize, flag = e
    with open(pack, 'rb') as f:
        f.seek(off)
        blob = f.read(csize)
    raw = mt_crypt(blob, seed)
    return zlib.decompress(raw)

for pack in [r'D:\MabinogiPotato\package\470_SQ.pack']:
    print('== PACK', pack)
    ents, dl = read_index(pack)
    print('entries:', len(ents))
    hit = [k for k in ents if 'appearance' in k.lower()]
    for k in sorted(hit):
        e = ents[k]
        print('  %-90s off=%-12d csize=%-8d usize=%-8d' % (k, e[1], e[2], e[3]))
