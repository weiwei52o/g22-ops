# -*- coding: utf-8 -*-
"""把 92394 的说明改成与实际产出相符。"""
import io, os, shutil

KEY = '48786'
NEW = '打开后可随机获得一件稀有服饰或装备：暗黑骑士全套、魔女斯卡哈系列、女妖服、头衔兑换券等。'

PATHS = [
    r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt',
    r'D:\g22\_newshop\server\wwwroot\web\updates\data\local\xml\ItemDB.china.txt',
    r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt',
]

for p in PATHS:
    if not os.path.exists(p):
        print('跳过（不存在）', p); continue
    raw = open(p, 'rb').read()
    bom = raw.startswith(b'\xef\xbb\xbf')
    txt = raw.decode('utf-8-sig')
    lines = txt.split('\n')
    hit = 0
    for i, ln in enumerate(lines):
        if ln.startswith(KEY + '\t'):
            old = ln
            lines[i] = KEY + '\t' + NEW
            hit += 1
    if hit != 1:
        print('!! %s 命中 %d 行，未写入' % (p, hit)); continue
    bak = p + '.bak_20261214_92394说明'
    if not os.path.exists(bak):
        shutil.copy2(p, bak)
    out = '\n'.join(lines)
    data = out.encode('utf-8')
    if bom:
        data = b'\xef\xbb\xbf' + data
    open(p, 'wb').write(data)
    print('写入', p, '旧:', old[:60], '-> 新:', NEW[:40], 'size', len(data))