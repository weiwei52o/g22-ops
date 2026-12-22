# -*- coding: utf-8 -*-
"""找出 data 目录有但 pack 缺的语言表，并检查是否被 pack 内 xml 引用"""
import os, struct, zlib, re, sys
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
        size = 0x10 * (nt + 1); name = lb[p:p+size-1]; p += size-1
    elif nt == 4:
        name = lb[p:p+0x5F]; p += 0x5F
    else:
        size = struct.unpack_from('<I', lb, p)[0]; p += 4; name = lb[p:p+size]; p += size
    nm = name.split(b'\0')[0].decode('utf-8', 'replace')
    idx[nm.lower()] = struct.unpack_from('<IIIIII', lb, p)
    p += 64

def pk(k):
    k = k.lower()
    if k not in idx: return None
    seed, z, o, cs, us, fl = idx[k]
    b = raw[ds+o:ds+o+cs]
    try: b = pp.mt_crypt(b, seed)
    except Exception: pass
    try: return zlib.decompress(b)
    except Exception: return b

def dec(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16', 'replace')
    if len(b) > 8 and b.count(b'\x00') > len(b)*0.25: return b.decode('utf-16-le', 'replace')
    return b.decode('utf-8-sig', 'replace')

pack_local = set(k for k in idx if k.startswith('local\\xml\\') and k.endswith('.txt'))
base = r'D:\MabinogiPotato\data\local\xml'
disk_local = set('local\\xml\\' + fn.lower() for fn in os.listdir(base) if fn.lower().endswith('.txt') and '.bak_' not in fn.lower())
missing = sorted(disk_local - pack_local)
extra = sorted(pack_local - disk_local)
print('data 有而 pack 无: %d 个' % len(missing))
for m in missing: print('   ', m)
print('\npack 有而 data 无: %d 个' % len(extra))
for m in extra[:20]: print('   ', m)

# 检查 pack 内所有 xml 里是否引用了这些缺失语言表的 key
print('\n=== 缺失语言表是否被 pack 内 xml 引用 ===')
need = {}
for m in missing:
    stem = os.path.basename(m)[:-10]  # 去掉 .china.txt
    need[stem.lower()] = 0
pat = re.compile(r'_LT\[xml\.([A-Za-z0-9_]+)\.(\d+)\]')
for k in idx:
    if not k.endswith('.xml'): continue
    b = pk(k)
    if not b: continue
    t = dec(b)
    for stem, num in pat.findall(t):
        s = stem.lower()
        if s in need: need[s] += 1
for stem, cnt in sorted(need.items(), key=lambda x: -x[1]):
    if cnt: print('   %-40s 被引用 %d 次' % (stem, cnt))
zero = [s for s, c in need.items() if c == 0]
print('   未被引用: %s' % zero)
