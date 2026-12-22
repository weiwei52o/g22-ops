# -*- coding: utf-8 -*-
"""三方对比：pack 内条目 vs 客户端 data 目录 vs 服务端（编码归一化）"""
import os, struct, zlib

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HEADER_LEN = 544

def walk(lb, count):
    p = 0; out = []
    for _ in range(count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10 * (nt + 1); name = lb[p:p+size-1]; p += size-1
        elif nt == 4:
            name = lb[p:p+0x5F]; p += 0x5F
        elif nt == 5:
            size = struct.unpack_from('<I', lb, p)[0]; p += 4
            name = lb[p:p+size]; p += size
        else:
            raise ValueError('bad nt %d' % nt)
        out.append((name.split(b'\0')[0].decode('utf-8', 'replace'), p))
        p += 64
    return out

f = open(PACK, 'rb')
hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
if data_len < 0: data_len += 1 << 32
lb = f.read(list_len)
data_start = HEADER_LEN + list_len
f.close()

idx = {}
for name, pos in walk(lb, count):
    s, z, o, cs, us, fl = struct.unpack_from('<IIIIII', lb, pos)
    idx[name.lower()] = (o, cs, us)

raw = open(PACK, 'rb').read()

def norm_bytes(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'):
        t = b.decode('utf-16', 'replace')
    else:
        t = b.decode('utf-8-sig', 'replace')
    lines = [l.rstrip() for l in t.replace('\r\n', '\n').split('\n')]
    lines = [l for l in lines if l.strip()]
    return '\n'.join(lines)

def pack_text(key):
    if key not in idx: return None
    o, cs, us = idx[key]
    blob = raw[data_start + o: data_start + o + cs]
    if cs < us:
        try: blob = zlib.decompress(blob)
        except Exception: pass
    return norm_bytes(blob)

def file_text(p):
    if not os.path.isfile(p): return None
    return norm_bytes(open(p, 'rb').read())

targets = [
    'local/xml/itemdb.china.txt',
    'local/xml/skillleveldescription.china.txt',
    'db/pet/petracedesc.xml',
    'db/pet/petskilltable.xml',
    'db/pet/petgenerationtable.xml',
    'db/urls.xml',
    'db/serverlist.xml',
]
SRV = r'D:\g22\_newshop\server\GameServer64_ch1\data'
CLI = r'D:\MabinogiPotato'

print('%-46s %-12s %-12s %-12s' % ('条目', 'pack', 'data目录', '服务端'))
print('-' * 90)
for t in targets:
    pk = pack_text(t)
    dp = os.path.join(CLI, t.replace('/', os.sep))
    dt = file_text(dp)
    # 服务端：语言表在 data\local\xml，db 表在 data\db
    if t.startswith('local/'):
        sp = os.path.join(SRV, 'local', 'xml', os.path.basename(t))
    else:
        sp = os.path.join(SRV, 'db', os.path.relpath(t, 'db'))
    st = file_text(sp)
    def mark(a, b):
        if a is None or b is None: return '-'
        return 'SAME' if a == b else 'DIFF'
    print('%-46s %-6s/%-5s %-6s/%-5s %-6s' % (
        t,
        'Y' if pk else 'N', mark(pk, dt),
        'Y' if dt else 'N', mark(dt, st),
        'Y' if st else 'N'))
    if pk and dt and pk != dt:
        pl = pk.split('\n'); dl = dt.split('\n')
        print('      pack %d 行 / data %d 行, 首个差异行:' % (len(pl), len(dl)))
        for i in range(max(len(pl), len(dl))):
            a = pl[i] if i < len(pl) else '<EOF>'
            b = dl[i] if i < len(dl) else '<EOF>'
            if a != b:
                print('        #%d pack: %s' % (i + 1, a[:100]))
                print('        #%d data: %s' % (i + 1, b[:100]))
                break
