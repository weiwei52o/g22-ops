# -*- coding: utf-8 -*-
"""把 pack1 里 ItemDB.china.txt 的『1000点卷礼箱』改成与实际发放一致的『50点券礼箱』，
   文字长度保持不变（不足处补空格），供 patch_pack_slot2 原地覆盖。"""
src = r'D:\G22_DIAG\_pack1_itemdb.txt'
dst = r'D:\G22_DIAG\_pack1_itemdb_new.txt'
raw = open(src, 'rb').read()
txt = raw.decode('utf-8')
pairs = [
    ('sq02433\t1000点卷礼箱', 'sq02433\t50点券礼箱  '),
    ('使用后可获得1000点卷，但不计入赞助活动和累计赞助。',
     '使用后可获得50点券，但不计入赞助活动和累计赞助。  '),
]
for old, new in pairs:
    ob, nb = old.encode('utf-8'), new.encode('utf-8')
    print('len', len(ob), len(nb), 'count', txt.count(old))
    assert len(ob) == len(nb), '长度不等，不能原地改'
    txt = txt.replace(old, new)
out = txt.encode('utf-8')
print('size', len(raw), '->', len(out))
assert len(raw) == len(out)
open(dst, 'wb').write(out)
print('written', dst)