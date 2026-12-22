# -*- coding: utf-8 -*-
"""
60010031 / 50100950：以本服原可用脚本为模板，改成与官方语义一致的简易版本
  60010031 -> 每个 1000 点券
  50100950 -> 每个 10000 点券
自动识别编码（UTF-16 BOM / cp949），输出与原文件同编码。
"""
import os, re, shutil, hashlib

DIRS = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item',
    r'D:\g22\_newshop\server\GameServer64_house\data\script\Event\Item',
]
PLAN = {'item60010031.mint': '1000', 'item50100950.mint': '10000'}


def load(p):
    d = open(p, 'rb').read()
    if d[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return d.decode('utf-16'), 'utf-16'
    try:
        return d.decode('cp949'), 'cp949'
    except UnicodeDecodeError:
        return d.decode('utf-8'), 'utf-8'


for d in DIRS:
    if not os.path.isdir(d):
        continue
    for fn, count in PLAN.items():
        live = os.path.join(d, fn)
        bak = live + '.bak_20261214_官方还原'
        if not os.path.exists(bak):
            print('无模板', live)
            continue
        text, enc = load(bak)
        m = re.search(r'count:\d+', text)
        if not m:
            print('模板无 count', live, enc)
            continue
        new_text = text[:m.start()] + 'count:' + count + text[m.end():]
        if not os.path.exists(live + '.bak_20261214_不兼容版'):
            shutil.copy2(live, live + '.bak_20261214_不兼容版')
        data = new_text.encode(enc)
        open(live, 'wb').write(data)
        print(f'{os.path.basename(d)}/{fn} enc={enc} {m.group()} -> count:{count} size={len(data)}')