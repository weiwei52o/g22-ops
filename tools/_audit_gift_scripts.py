# -*- coding: utf-8 -*-
"""对比线上服务端礼包脚本与官方原版（_origshop\\small\\礼包），列出被改动过的。"""
import os, hashlib, re

OFF = r'D:\g22\_origshop\small\礼包'
LIVE_DIRS = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item',
]

def h(p):
    with open(p, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()

def count_add(p):
    try:
        b = open(p, 'rb').read()
        return b.count(b'additemex')
    except Exception:
        return -1

off = {}
for root, _, files in os.walk(OFF):
    for fn in files:
        if fn.lower().endswith('.mint'):
            p = os.path.join(root, fn)
            off.setdefault(fn.lower(), []).append(p)

print('官方脚本数(唯一文件名):', len(off))

for live in LIVE_DIRS:
    same = diff = only_live = 0
    rows = []
    for fn in sorted(os.listdir(live)):
        if not fn.lower().endswith('.mint'):
            continue
        lp = os.path.join(live, fn)
        cands = off.get(fn.lower())
        if not cands:
            only_live += 1
            continue
        lh = h(lp)
        if any(h(c) == lh for c in cands):
            same += 1
        else:
            diff += 1
            la = count_add(lp)
            oa = max(count_add(c) for c in cands)
            rows.append((fn, os.path.getsize(lp), la, os.path.getsize(cands[0]), oa))
    print(f'\n[{live}]')
    print(f'一致={same} 被改={diff} 官方无此文件={only_live}')
    print('--- 被改清单（文件, 线上大小, 线上additem数, 官方大小, 官方additem数）---')
    for r in rows:
        print('  %-22s %7d %3d | %7d %3d' % r)