# -*- coding: utf-8 -*-
"""把线上礼包脚本全部还原成官方原版（ch1 + house），逐文件备份。"""
import os, hashlib, shutil

OFF = r'D:\g22\_origshop\small\礼包'
DIRS = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item',
    r'D:\g22\_newshop\server\GameServer64_house\data\script\Event\Item',
]

def h(p):
    with open(p, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()

off = {}
for root, _, files in os.walk(OFF):
    for fn in files:
        if fn.lower().endswith('.mint'):
            off.setdefault(fn.lower(), os.path.join(root, fn))

done, skipped, missing = [], [], []
for d in DIRS:
    if not os.path.isdir(d):
        continue
    for fn in sorted(os.listdir(d)):
        if not fn.lower().endswith('.mint'):
            continue
        src = off.get(fn.lower())
        if not src:
            missing.append(fn)
            continue
        live = os.path.join(d, fn)
        if h(live) == h(src):
            skipped.append(fn)
            continue
        bak = live + '.bak_20261214_官方还原'
        if not os.path.exists(bak):
            shutil.copy2(live, bak)
        shutil.copy2(src, live)
        done.append((os.path.basename(d), fn, os.path.getsize(live)))

print('已还原:', len(done))
for r in done:
    print('  ', r[0], r[1], r[2])
print('已一致跳过:', len(skipped))
print('官方无对应:', len(missing))