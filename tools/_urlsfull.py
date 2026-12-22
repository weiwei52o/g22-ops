# -*- coding: utf-8 -*-
import os, struct, zlib, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HL = 544
f = open(PACK, 'rb'); hdr = f.read(HL)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
lb = f.read(list_len); f.close()
ds = HL + list_len
raw = open(PACK, 'rb').read()
idx = {}; p = 0
for _ in range(count):
    nt = lb[p]; p += 1
    if nt <= 3:
        size = 0x10*(nt+1); name = lb[p:p+size-1]; p += size-1
    elif nt == 4:
        name = lb[p:p+0x5F]; p += 0x5F
    else:
        size = struct.unpack_from('<I', lb, p)[0]; p += 4; name = lb[p:p+size]; p += size
    nm = name.split(b'\0')[0].decode('utf-8', 'replace')
    idx[nm.lower()] = struct.unpack_from('<IIIIII', lb, p)
    p += 64

def pk(k):
    seed, z, o, cs, us, fl = idx[k.lower()]
    b = raw[ds+o:ds+o+cs]
    try: b = pp.mt_crypt(b, seed)
    except Exception: pass
    return zlib.decompress(b)

def dec(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16')
    return b.decode('utf-8-sig')

P = dec(pk('db\\urls.xml')).replace('\r\n', '\n')
D = dec(open(r'D:\MabinogiPotato\data\db\urls.xml', 'rb').read()).replace('\r\n', '\n')
pl = P.split('\n'); dl = D.split('\n')
print('pack 行 %d / data 行 %d' % (len(pl), len(dl)))
# 逐行比较，找所有不同
import difflib
for i, (a, b) in enumerate(zip(pl, dl)):
    if a != b:
        print('\n--- 行 %d ---' % (i+1))
        # 找出第一个不同的位置
        j = 0
        while j < min(len(a), len(b)) and a[j] == b[j]: j += 1
        print('pack: ...%s' % a[max(0, j-60):j+120])
        print('data: ...%s' % b[max(0, j-60):j+120])
print('\n长度 pack=%d data=%d 差=%d' % (len(P), len(D), len(D)-len(P)))
