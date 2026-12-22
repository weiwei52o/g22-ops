# -*- coding: utf-8 -*-
"""92395 / 92396 说明也改成与实际随机池相符，避免再出现"写的和开的不一样"。"""
import os, shutil

FIX = {
    '48793': '打开后可随机获得一件稀有道具：金·蓝·紫·红色火焰翅膀、尖端级光剑、宴会礼服、谜之套装等。',
    '48794': '打开后可随机获得一件稀有服饰：草花卡牌正装·时装、喵咪披风、女仆装·男仆装、雪兔茶会正装等。',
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
    changed = []
    for k, v in FIX.items():
        for i, ln in enumerate(lines):
            if ln.startswith(k + '\t'):
                changed.append((k, ln[:40]))
                lines[i] = k + '\t' + v
                break
    bak = p + '.bak_20261214_宝箱说明'
    if not os.path.exists(bak):
        shutil.copy2(p, bak)
    data = '\n'.join(lines).encode('utf-8')
    if bom:
        data = b'\xef\xbb\xbf' + data
    open(p, 'wb').write(data)
    print('写入', p, 'size', len(data), '改动', [c[0] for c in changed])