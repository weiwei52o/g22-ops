# -*- coding: utf-8 -*-
"""校验 pack 内签到相关表是否已清零"""
import struct, zlib, re, sys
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

checks = [
    ('db\\newattendance2017desc.xml', r'MaxDay\s*=\s*"(\d+)"', 'MaxDay'),
    ('db\\attendance.xml', r'TotalDay\s*=\s*"(\d+)"', 'TotalDay'),
]
for k, pat, label in checks:
    b = pk(k)
    if not b:
        print('%-36s pack 内无此条目' % k); continue
    t = dec(b)
    vals = re.findall(pat, t)
    nonzero = [v for v in vals if v not in ('0',)]
    print('%-36s 共 %3d 处 %-9s 非零 %d 处  %s' % (k, len(vals), label, len(nonzero), sorted(set(vals))[:6]))

# basiceventlist 里签到事件的文案
b = pk('db\\basiceventlist.xml')
if b:
    t = dec(b)
    for ev in ('attendance_event_2014', 'DailyLoginEvent'):
        for m in re.finditer(ev, t):
            seg = t[max(0, m.start()-200):m.start()+400]
            pm = re.search(r'progress_msg\s*=\s*"([^"]*)"', seg)
            print('%s 附近 progress_msg = %r' % (ev, pm.group(1) if pm else '未在邻近段落找到'))
            break
