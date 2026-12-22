# -*- coding: utf-8 -*-
"""查看"客户端内容少于服务端"的几个 layout 表的实际差异。"""
import os, struct, zlib, difflib, sys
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
        out.append((name.split(b'\0')[0].decode('utf-8','replace'), p)); p += 64
    return out

def decode(b):
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16','replace')
    if b[:3] == b'\xef\xbb\xbf': return b.decode('utf-8-sig','replace')
    try: return b.decode('utf-8')
    except UnicodeDecodeError: return b.decode('utf-16-le','replace')

targets = [
    r'db\layout2\commerce\postview.xml',
    r'db\layout2\enterworldview\enterworldviewdata.xml',
    r'db\layout2\smartcontent\smartcontentmain.xml',
    r'db\npcscriptlink_kor.xml',
    r'db\layout2\worldmap\belfastmap_g20.xml',
]
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
sroot = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
f = open(pack, 'rb'); hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
lb = f.read(list_len)
ents = {}
for name, pos in walk(lb, count):
    s,z,o,cs,us,fl = struct.unpack_from('<IIIIII', lb, pos)
    ents[name.lower()] = (o, cs, us, s)

for t in targets:
    k = t.lower()
    print('\n' + '='*88); print('###', t)
    if k not in ents:
        print('  pack 内无此条目'); continue
    o, cs, us, seed = ents[k]
    f.seek(HEADER_LEN + list_len + o)
    ct = decode(zlib.decompress(pp.mt_crypt(f.read(cs), seed))).splitlines()
    sp = os.path.join(sroot, t[3:])
    st = decode(open(sp, 'rb').read()).splitlines()
    print('  客户端 %d 行 / 服务端 %d 行' % (len(ct), len(st)))
    d = list(difflib.unified_diff([x.rstrip() for x in ct], [x.rstrip() for x in st], '客户端', '服务端', n=1, lineterm=''))
    print('\n'.join(d[:45]) if d else '  （无行级差异）')
    if len(d) > 45: print('  ... 共 %d 行差异' % len(d))
f.close()
