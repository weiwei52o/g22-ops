# -*- coding: utf-8 -*-
"""把 92393「겨울 여왕의 크리스탈」的韩文名/说明翻成中文。"""
import os, shutil

FIX = {
    '48647': '冬之女王的水晶',
    '48648': '如冰封般寒冷却又美丽的冬之女王水晶箱。里面可获得新款雪球飞行玩偶、新款滑冰服饰，以及滑雪板服饰。',
}
PATHS = [
    r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt',
    r'D:\g22\_newshop\server\wwwroot\web\updates\data\local\xml\ItemDB.china.txt',
    r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt',
]
for p in PATHS:
    if not os.path.exists(p):
        print('跳过', p); continue
    raw = open(p, 'rb').read()
    bom = raw.startswith(b'\xef\xbb\xbf')
    lines = raw.decode('utf-8-sig').split('\n')
    done = []
    for k, v in FIX.items():
        for i, ln in enumerate(lines):
            if ln.startswith(k + '\t'):
                done.append((k, ln[:30]))
                lines[i] = k + '\t' + v
                break
    bak = p + '.bak_20261214_冬季女王'
    if not os.path.exists(bak):
        shutil.copy2(p, bak)
    data = '\n'.join(lines).encode('utf-8')
    if bom:
        data = b'\xef\xbb\xbf' + data
    open(p, 'wb').write(data)
    print('写入', p, len(data), 'B, 改动', [d[0] for d in done])