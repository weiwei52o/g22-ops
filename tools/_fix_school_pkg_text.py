# -*- coding: utf-8 -*-
"""把 93848/93849 学生时代礼包的 4 个文本键从韩文改成中文（保持键顺序，行内替换值）。"""
import re, hashlib, shutil, os

UPD = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'

NEW = {
    '59639': '学生时代礼包（男）',
    '59640': '学生时代礼包（女）',
    '59641': '打开后可获得男生校服购物袋与随机特别道具。',
    '59642': '打开后可获得女生校服购物袋与随机特别道具。',
}

bak = UPD + '.bak_20261214_学生时代'
if not os.path.exists(bak):
    shutil.copy2(UPD, bak)
    print('备份 ->', bak)

raw = open(UPD, 'rb').read()
text = raw.decode('utf-8-sig')
had_bom = raw[:3] == b'\xef\xbb\xbf'
lines = text.split('\n')
hit = {}
for i, line in enumerate(lines):
    body = line.rstrip('\r')
    k, sep, _v = body.partition('\t')
    if sep and k in NEW:
        cr = '\r' if line.endswith('\r') else ''
        lines[i] = k + '\t' + NEW[k] + cr
        hit[k] = True
print('替换命中:', sorted(hit.keys()))
missing = [k for k in NEW if k not in hit]
if missing:
    raise SystemExit('缺少键: %s' % missing)

out = '\n'.join(lines).encode('utf-8')
if had_bom:
    out = b'\xef\xbb\xbf' + out
open(UPD, 'wb').write(out)
print('新大小', len(out), 'sha256', hashlib.sha256(out).hexdigest())