# -*- coding: utf-8 -*-
src = r'D:\G22_DIAG\_pack1_itemdb_root.txt'
dst = r'D:\G22_DIAG\_pack1_itemdb_root_new.txt'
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
    assert len(ob) == len(nb)
    txt = txt.replace(old, new)
out = txt.encode('utf-8')
print('size', len(raw), '->', len(out))
assert len(raw) == len(out)
open(dst, 'wb').write(out)
print('written', dst)