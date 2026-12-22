# -*- coding: utf-8 -*-
"""从 pack 解出条目，检查 _LT[xml.X.N] 引用是否在对应语言表里有定义"""
import os, struct, zlib, re, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HL = 544

f = open(PACK, 'rb'); hdr = f.read(HL)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
if data_len < 0: data_len += 1 << 32
lb = f.read(list_len); f.close()
ds = HL + list_len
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
    idx[nm.lower()] = (seed, o, cs, us, nm)
    p += 64

def pk_bytes(key):
    k = key.lower()
    if k not in idx: return None
    seed, o, cs, us, nm = idx[k]
    blob = raw[ds + o: ds + o + cs]
    try: blob = pp.mt_crypt(blob, seed)
    except Exception: pass
    try: return zlib.decompress(blob)
    except Exception: return blob

def dec(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16', 'replace')
    if len(b) > 8 and b.count(b'\x00') > len(b) * 0.25: return b.decode('utf-16-le', 'replace')
    return b.decode('utf-8-sig', 'replace')

def lang_keys(txt_name):
    b = pk_bytes('local\\xml\\' + txt_name)
    if not b: return None
    keys = set()
    for line in dec(b).replace('\r\n', '\n').split('\n'):
        m = re.match(r'^\s*(\d+)\s', line)
        if m: keys.add(int(m.group(1)))
    return keys

# 待检查的 xml 表 -> 对应语言表
pairs = [
    ('db\\layout.xml', 'layout.china.txt'),
    ('db\\layout2\\event\\eventpopupbuttonlistview.xml', 'layout.china.txt'),
    ('db\\basiceventlist.xml', 'basiceventlist.china.txt'),
    ('db\\newattendance2017desc.xml', 'newattendance2017desc.china.txt'),
    ('db\\attendance.xml', 'attendance.china.txt'),
]
print('=== _LT 引用完整性 ===')
for xmlp, langp in pairs:
    b = pk_bytes(xmlp)
    if not b:
        print('%-50s pack 内无此条目' % xmlp); continue
    t = dec(b)
    refs = set(int(x) for x in re.findall(r'_LT\[xml\.' + re.escape(langp.split('.')[0]) + r'\.(\d+)\]', t, re.I))
    if not refs:
        # 尝试通用匹配
        refs = set(int(x) for x in re.findall(r'_LT\[xml\.[a-z0-9_]+\.(\d+)\]', t, re.I))
    lk = lang_keys(langp)
    if lk is None:
        print('%-50s 语言表 %s 缺失' % (xmlp, langp)); continue
    missing = sorted(r for r in refs if r not in lk)
    print('%-50s 引用 %5d 个 key, 语言表 %6d 条, 缺 %d' % (xmlp, len(refs), len(lk), len(missing)))
    if missing[:10]:
        print('      缺省 key: %s' % missing[:10])
