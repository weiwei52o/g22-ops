# -*- coding: utf-8 -*-
"""1) 查 40 个客户端缺失道具是否被商城/掉落/任务引用  2) 查 itemdb 槽位容量"""
import os, re, struct, sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')

missing = [str(x) for x in list(range(100000, 100027)) + list(range(50100039, 50100052))]
root = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
hits = {}
pats = [(m, re.compile((r'(?<!\d)' + m + r'(?!\d)').encode('utf-8'))) for m in missing]
scanned = 0
for dp, dn, fn in os.walk(root):
    for f in fn:
        if not f.lower().endswith(('.xml', '.txt', '.mint', '.lua')): continue
        full = os.path.join(dp, f)
        if os.path.getsize(full) > 30e6: continue
        try:
            data = open(full, 'rb').read()
        except Exception:
            continue
        scanned += 1
        for m, p in pats:
            if p.search(data):
                hits.setdefault(m, []).append(os.path.relpath(full, root))

print('扫描文件 %d 个' % scanned)
print('\n被引用的缺失道具:')
for m in sorted(hits, key=int):
    files = hits[m]
    print('  %-10s 出现于 %d 个文件: %s' % (m, len(files), ', '.join(files[:4])))
if not hits:
    print('  （无引用）')

# itemdb 槽位容量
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

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
f = open(pack, 'rb'); hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
lb = f.read(list_len); f.close()
offs = []
for name, pos in walk(lb, count):
    s,z,o,cs,us,fl = struct.unpack_from('<IIIIII', lb, pos)
    if o > 0 and cs > 0: offs.append((o, cs, us, name))
offs.sort()
for i,(o,cs,us,name) in enumerate(offs):
    if name.lower() == 'db\\itemdb.xml':
        nxt = offs[i+1][0] if i+1 < len(offs) else data_len
        print('\nitemdb: off=%d csize=%d usize=%d  下一条=%s 槽位容量=%d  余量=%d'
              % (o, cs, us, offs[i+1][3], nxt-o, nxt-o-cs))
        break
