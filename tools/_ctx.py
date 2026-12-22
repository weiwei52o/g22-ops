# -*- coding: utf-8 -*-
import re

def load(p):
    d = open(p, 'rb').read()
    if d[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return d.decode('utf-16'), 'utf-16'
    return d.decode('utf-8', 'replace'), 'utf-8'

for path in (r'D:\G22_DIAG\_pack470_itemdb.xml', r'D:\G22_DIAG\_pack_db_itemdb.xml', r'D:\G22_DIAG\_pack1_db_itemdb.xml'):
    try:
        t, enc = load(path)
    except Exception as e:
        print(path, '读取失败', e); continue
    print('==', path, enc, len(t))
    for i in ['50002010', '50100040', '92393', '50100039', '93848']:
        m = re.search(r'ID="' + i + r'"', t)
        print('   ', i, '精确ID命中' if m else '未命中', '| 裸串出现', t.count(i))