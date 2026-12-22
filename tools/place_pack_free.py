# -*- coding: utf-8 -*-
"""把新内容写进 pack 的"未引用空档"（不占用任何条目的槽位，包大小不变）。
用法: py place_pack_free.py <pack> <内部路径> <新文件> <目标off>
"""
import sys, os, struct, zlib, random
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

pack, inner, newfile = sys.argv[1], sys.argv[2], sys.argv[3]
target_off = int(sys.argv[4])

f = open(pack, 'r+b')
hdr = f.read(HEADER_LEN)
sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
if data_len < 0: data_len += 1 << 32
lb = bytearray(f.read(list_len))

entries = walk(lb, count)
rec = None
for name, pos in entries:
    if name.lower() == inner.lower():
        rec = pos
if rec is None:
    raise SystemExit('no entry: %s' % inner)
o_seed, o_zero, o_off, o_csize, o_usize, o_flag = struct.unpack_from('<IIIIII', lb, rec)
print('原条目 off=%d csize=%d usize=%d' % (o_off, o_csize, o_usize))

content = open(newfile, 'rb').read()
blob = zlib.compress(content, 9)
seed = random.randint(1, 0x7FFFFFFF)
if fmt != 1:
    blob = pp.mt_crypt(blob, seed)
print('新内容 %d B -> 压缩加密 %d B' % (len(content), len(blob)))

# 冲突检查：目标区间不得与任何"有效条目"（off>0 且 csize>0）重叠
lo, hi = target_off, target_off + len(blob)
if hi > data_len:
    raise SystemExit('越界: %d > data_len %d' % (hi, data_len))
clash = []
for name, pos in entries:
    s, z, o, cs, us, fl = struct.unpack_from('<IIIIII', lb, pos)
    if o > 0 and cs > 0 and not (o + cs <= lo or o >= hi):
        clash.append((name, o, o + cs))
if clash:
    raise SystemExit('区间被占用: %s' % clash[:3])

f.seek(HEADER_LEN + list_len + target_off)
f.write(blob)
struct.pack_into('<IIIIII', lb, rec, seed, 0, target_off, len(blob), len(content), 1)
f.seek(HEADER_LEN)
f.write(bytes(lb))
f.flush(); os.fsync(f.fileno()); f.close()
print('OK off=%d..%d csize=%d usize=%d 文件大小=%d' % (lo, hi, len(blob), len(content), os.path.getsize(pack)))

g = open(pack, 'rb')
h2 = g.read(HEADER_LEN)
c2, l2, b2, d2 = struct.unpack_from('<iiIi', h2, 512)
lb2 = g.read(l2)
r2 = dict((n.lower(), p) for n, p in walk(lb2, c2))[inner.lower()]
s2, z2, of2, cs2, us2, fl2 = struct.unpack_from('<IIIIII', lb2, r2)
g.seek(HEADER_LEN + l2 + of2)
plain = zlib.decompress(pp.mt_crypt(g.read(cs2), s2)).decode('utf-16')
g.close()
print('复核: off=%d csize=%d usize=%d 一致=%s' % (of2, cs2, us2, plain == content.decode('utf-16')))
print('NEXT_OFF=%d' % (lo + len(blob)))
