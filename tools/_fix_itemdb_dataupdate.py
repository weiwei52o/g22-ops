# -*- coding: utf-8 -*-
"""把更新站 data/local/xml/ItemDB.china.txt 里的 1000 点券文案改成 50 点券文案（字节级替换）。"""
import io, os, shutil, sys, hashlib

P = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'
bak = P + '.bak_20261214_点券礼箱'
if not os.path.exists(bak):
    shutil.copy2(P, bak)
    print('备份 ->', bak)

raw = open(P, 'rb').read()
print('原大小', len(raw))

pairs = [
    ('1000点卷礼箱', '50点券礼箱'),
    ('使用后可获得1000点卷，但不计入赞助活动和累计赞助。', '使用后可获得50点券，但不计入赞助活动和累计赞助。'),
]
out = raw
for old, new in pairs:
    ob, nb = old.encode('utf-8'), new.encode('utf-8')
    n = out.count(ob)
    print('替换', old, '->', new, '出现', n, '次')
    out = out.replace(ob, nb)

# 校验：不能残留旧串
leftover = out.count('1000点卷礼箱'.encode('utf-8')) + out.count('获得1000点卷'.encode('utf-8'))
print('残留旧文案 次数', leftover)
assert leftover == 0, '还有残留，未写入'

open(P, 'wb').write(out)
print('新大小', len(out), 'sha256', hashlib.sha256(out).hexdigest())