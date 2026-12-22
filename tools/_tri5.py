# -*- coding: utf-8 -*-
"""正确解出 pack 条目（mt_crypt + zlib），做 pack / data / 服务端 三方内容对比"""
import os, struct, zlib, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HL = 544

f = open(PACK, 'rb'); hdr = f.read(HL)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
if data_len < 0: data_len += 1 << 32
lb = f.read(list_len); f.close()
data_start = HL + list_len
raw = open(PACK, 'rb').read()

idx = {}
p = 0
for _ in range(count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10 * (nt + 1); name = lb[p:p+size-1]; p += size-1
    elif nt == 4:
        name = lb[p:p+0x5F]; p += 0x5F
    else:
        size = struct.unpack_from('<I', lb, p)[0]; p += 4
        name = lb[p:p+size]; p += size
    nm = name.split(b'\0')[0].decode('utf-8', 'replace')
    seed, z, o, cs, us, fl = struct.unpack_from('<IIIIII', lb, p)
    idx[nm.lower()] = (seed, o, cs, us)
    p += 64

def decode(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16', 'replace')
    if len(b) > 8 and b.count(b'\x00') > len(b) * 0.25: return b.decode('utf-16-le', 'replace')
    return b.decode('utf-8-sig', 'replace')

def norm(b):
    t = decode(b)
    return '\n'.join(x.rstrip() for x in t.replace('\r\n', '\n').split('\n') if x.strip())

def pk_bytes(key):
    k = key.lower()
    if k not in idx: return None
    seed, o, cs, us = idx[k]
    blob = raw[data_start + o: data_start + o + cs]
    try:
        plain_comp = pp.mt_crypt(blob, seed)
    except Exception:
        plain_comp = blob
    try:
        return zlib.decompress(plain_comp)
    except Exception:
        try: return zlib.decompressobj(-15).decompress(plain_comp)
        except Exception: return plain_comp

def ft(p):
    return open(p, 'rb').read() if os.path.isfile(p) else None

SRV = r'D:\g22\_newshop\server\GameServer64_ch1\data'
CLI = r'D:\MabinogiPotato\data'
targets = ['local\\xml\\itemdb.china.txt', 'local\\xml\\skillleveldescription.china.txt',
           'db\\pet\\petracedesc.xml', 'db\\pet\\petskilltable.xml', 'db\\pet\\petgenerationtable.xml',
           'db\\urls.xml', 'db\\serverlist.xml']

print('%-44s %10s %10s %10s  %-9s %-9s %-9s' % ('条目', 'pack解出', 'data', '服务端', 'P=S', 'P=D', 'D=S'))
for t in targets:
    pb = pk_bytes(t)
    db_ = ft(os.path.join(CLI, t))
    sb = ft(os.path.join(SRV, t))
    P = norm(pb) if pb else None
    D = norm(db_) if db_ else None
    S = norm(sb) if sb else None
    def eq(x, y): return '-' if (x is None or y is None) else ('SAME' if x == y else 'DIFF')
    print('%-44s %10s %10s %10s  %-9s %-9s %-9s' % (
        t, len(pb) if pb else 'X', len(db_) if db_ else 'X', len(sb) if sb else 'X',
        eq(P, S), eq(P, D), eq(D, S)))
    if P and D and P != D:
        pl = P.split('\n'); dl = D.split('\n')
        print('      pack %d 行 / data %d 行' % (len(pl), len(dl)))
        for i in range(min(len(pl), len(dl))):
            if pl[i] != dl[i]:
                print('        #%d pack: %s' % (i + 1, pl[i][:110]))
                print('        #%d data: %s' % (i + 1, dl[i][:110]))
                break
