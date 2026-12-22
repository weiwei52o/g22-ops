# -*- coding: utf-8 -*-
"""归一化比较（忽略换行符/BOM/行尾空白），找出真正内容不同的文件。"""
import os, sys, hashlib

def norm(b):
    if b.startswith(b'\xef\xbb\xbf'):
        b = b[3:]
    b = b.replace(b'\r\n', b'\n').replace(b'\r', b'\n')
    lines = [ln.rstrip() for ln in b.split(b'\n')]
    return b'\n'.join(lines)

def snapshot(root):
    out = {}
    for dp, dn, fn in os.walk(root):
        for f in fn:
            full = os.path.join(dp, f)
            rel = os.path.relpath(full, root).lower()
            out[rel] = full
    return out

A = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
B = r'D:\g22\_newshop\server\GameServer64_house\data\db'
a = snapshot(A); b = snapshot(B)
print('ch1=%d house=%d' % (len(a), len(b)))

real = []
same_size_diff = 0
for rel in sorted(set(a) & set(b)):
    if '.bak' in rel:
        continue
    sa = os.path.getsize(a[rel]); sb = os.path.getsize(b[rel])
    if sa == sb:
        continue
    da = norm(open(a[rel], 'rb').read())
    db = norm(open(b[rel], 'rb').read())
    if da == db:
        same_size_diff += 1
        continue
    real.append((rel, len(da), len(db), len(db) - len(da)))

print('归一化后仍然不同: %d  (纯换行差异 %d)' % (len(real), same_size_diff))
print('\n%-58s %10s %10s %10s' % ('文件', 'ch1', 'house', '差'))
for rel, la, lb, d in sorted(real, key=lambda x: -abs(x[3]))[:40]:
    print('%-58s %10d %10d %+10d' % (rel, la, lb, d))
