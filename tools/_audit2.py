# -*- coding: utf-8 -*-
"""重审"客户端 pack vs 服务端"的全部同名不同大小文件，用编码归一化消除假差异。"""
import os, re, struct, zlib, hashlib, sys, time
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

HEADER_LEN = 544

def walk(lb, count):
    p = 0; out = []
    for _ in range(count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10*(nt+1); name = lb[p:p+size-1]; p += size-1
        elif nt == 4:
            name = lb[p:p+0x5F]; p += 0x5F
        elif nt == 5:
            size = struct.unpack_from('<I', lb, p)[0]; p += 4
            name = lb[p:p+size]; p += size
        else:
            raise ValueError('bad nt')
        out.append((name.split(b'\0')[0].decode('utf-8','replace'), p)); p += 64
    return out

def decode(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return b.decode('utf-16', 'replace')
    if b[:3] == b'\xef\xbb\xbf':
        return b.decode('utf-8-sig', 'replace')
    try:
        return b.decode('utf-8')
    except UnicodeDecodeError:
        return b.decode('utf-16-le', 'replace')

def norm(t):
    t = t.replace('\x00', '')
    t = t.replace('\r\n', '\n').replace('\r', '\n')
    return '\n'.join(ln.rstrip() for ln in t.split('\n')).strip()

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
sroot = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
t0 = time.time()
f = open(pack, 'rb')
hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
lb = f.read(list_len)
ents = {}
for name, pos in walk(lb, count):
    s,z,o,cs,us,fl = struct.unpack_from('<IIIIII', lb, pos)
    if o > 0 and cs > 0 and name.lower().startswith('db\\'):
        ents[name.lower()] = (o, cs, us, s)

# 服务端文件清单
srv = {}
for dp, dn, fn in os.walk(sroot):
    for fn_ in fn:
        if '.bak' in fn_.lower(): continue
        full = os.path.join(dp, fn_)
        rel = 'db\\' + os.path.relpath(full, sroot).lower()
        srv[rel] = full

same = 0; diff = []
for rel, (o, cs, us, seed) in ents.items():
    if rel not in srv: continue
    sp = srv[rel]
    if os.path.getsize(sp) == us:   # usize 相同已在上轮算过；这里只处理大小不同的
        same += 1
        continue
    f.seek(HEADER_LEN + list_len + o)
    raw = f.read(cs)
    try:
        ct = norm(decode(zlib.decompress(pp.mt_crypt(raw, seed))))
    except Exception as e:
        diff.append((rel, -1, -1, '解压失败:%s' % e)); continue
    st = norm(decode(open(sp, 'rb').read()))
    if ct == st:
        same += 1
        continue
    diff.append((rel, len(ct), len(st), ''))
f.close()

print('同名条目 %d ；归一化后内容相同 %d ；仍有差异 %d  (%.1fs)\n'
      % (len([r for r in ents if r in srv]), same, len(diff), time.time()-t0))
print('%-56s %10s %10s %10s' % ('文件', '客户端', '服务端', '差'))
for rel, a, b, note in sorted([d for d in diff if d[1] >= 0], key=lambda x: -abs(x[2]-x[1]))[:50]:
    print('%-56s %10d %10d %+10d' % (rel, a, b, b-a))
for rel, a, b, note in [d for d in diff if d[1] < 0]:
    print('%-56s %s' % (rel, note))
