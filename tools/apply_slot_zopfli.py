# -*- coding: utf-8 -*-
"""用 zopfli 压缩打等长槽位补丁（文件大小不变）。"""
import struct, zlib, sys, os, random
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
import zopfli.zlib as zzlib

pack = sys.argv[1]
inner = sys.argv[2]
newfile = sys.argv[3]

HEADER_LEN = 544
f = open(pack, 'r+b')
hdr = bytearray(f.read(HEADER_LEN))
sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
if data_len < 0:
    data_len += 1 << 32
lb = bytearray(f.read(list_len))

def walk(lb, count):
    p = 0
    out = []
    for _ in range(count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10 * (nt + 1); name = lb[p:p + size - 1]; p += size - 1
        elif nt == 4:
            name = lb[p:p + 0x5F]; p += 0x5F
        elif nt == 5:
            sz = struct.unpack_from('<I', lb, p)[0]; p += 4; name = lb[p:p + sz]; p += sz
        else:
            raise SystemExit('bad nt')
        out.append((name.split(b'\0')[0].decode('utf-8', 'replace'), p))
        p += 64
    return out

entries = walk(lb, count)
rec = None
for name, pos in entries:
    if name.lower() == inner.lower():
        rec = pos
if rec is None:
    raise SystemExit('no entry')

o_seed, o_zero, o_off, o_csize, o_usize, o_flag = struct.unpack_from('<IIIIII', lb, rec)
print('原条目 seed=%d off=%d csize=%d usize=%d' % (o_seed, o_off, o_csize, o_usize))

offs = []
for name, pos in entries:
    s, z, o, cs, us, fl = struct.unpack_from('<IIIIII', lb, pos)
    if o > 0:
        offs.append(o)
next_off = min([x for x in offs if x > o_off], default=data_len)
cap = next_off - o_off
print('物理容量 %d B' % cap)

content = open(newfile, 'rb').read()
blob = zzlib.compress(content)
seed = random.randint(1, 0x7FFFFFFF)
if fmt != 1:
    blob = pp.mt_crypt(blob, seed)
print('新内容 %d B -> zopfli+加密 %d B（容量 %d B）' % (len(content), len(blob), cap))
if len(blob) > cap:
    raise SystemExit('塞不进')

f.seek(HEADER_LEN + list_len + o_off)
f.write(blob)
struct.pack_into('<IIIIII', lb, rec, seed, 0, o_off, len(blob), len(content), 1)
f.seek(HEADER_LEN)
f.write(bytes(lb))
f.flush(); os.fsync(f.fileno()); f.close()
print('写入完成，文件大小 %d' % os.path.getsize(pack))

# 复核
g = open(pack, 'rb')
h2 = g.read(HEADER_LEN)
c2, l2, b2, d2 = struct.unpack_from('<iiIi', h2, 512)
lb2 = g.read(l2)
r2 = dict((n.lower(), p) for n, p in walk(lb2, c2))[inner.lower()]
s2, z2, of2, cs2, us2, fl2 = struct.unpack_from('<IIIIII', lb2, r2)
g.seek(HEADER_LEN + l2 + of2)
plain = zlib.decompress(pp.mt_crypt(g.read(cs2), s2))
g.close()
print('复核: csize=%d usize=%d 一致=%s' % (cs2, us2, plain == content))
