# -*- coding: utf-8 -*-
"""分析 pack 内的物理空档（条目之间的未引用字节），找出可安置新数据的位置。"""
import sys, os, struct
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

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
            raise ValueError('bad nt')
        out.append((name.split(b'\0')[0].decode('utf-8', 'replace'), p))
        p += 64
    return out

pack = sys.argv[1]
f = open(pack, 'rb')
hdr = f.read(HEADER_LEN)
sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
if data_len < 0: data_len += 1 << 32
lb = f.read(list_len)
data_start = HEADER_LEN + list_len
print('count=%d list_len=%d data_len=%d data_start=%d 文件=%d' % (count, list_len, data_len, data_start, os.path.getsize(pack)))

ents = []
for name, pos in walk(lb, count):
    s, z, o, cs, us, fl = struct.unpack_from('<IIIIII', lb, pos)
    if o > 0 and cs > 0:
        ents.append((o, o + cs, name, cs, us))
ents.sort()
print('有效数据条目=%d' % len(ents))

# 空档 = 上一条结束 到下一条开始
gaps = []
prev_end = 0
prev_name = '<start>'
for (o, e, name, cs, us) in ents:
    if o > prev_end:
        gaps.append((prev_end, o, o - prev_end, prev_name))
    if e > prev_end:
        prev_end = e
    prev_name = name
if data_len > prev_end:
    gaps.append((prev_end, data_len, data_len - prev_end, prev_name))

gaps.sort(key=lambda g: -g[2])
print('\n=== 最大 15 个空档 ===')
for s, e, n, after in gaps[:15]:
    print('  GAP off=%d..%d  len=%d  (紧跟 %s)' % (s, e, n, after))

# 检查目标空档内容
for s, e, n, after in gaps[:6]:
    f.seek(data_start + s)
    chunk = f.read(min(n, 4096))
    zero = chunk.count(0)
    print('  [%d..%d] 前4KB 零字节占比 %.1f%%' % (s, e, zero * 100.0 / max(1, len(chunk))))
f.close()

# 目标：petracedesc 之后
for (o, e, name, cs, us) in ents:
    if name.lower().endswith('petracedesc.xml'):
        print('\npetracedesc: off=%d end=%d csize=%d usize=%d' % (o, e, cs, us))
        # 找紧随其后的条目
        for (o2, e2, n2, c2, u2) in ents:
            if o2 > o:
                print('  下一条: %s off=%d  空档=%d' % (n2, o2, o2 - e))
                break
