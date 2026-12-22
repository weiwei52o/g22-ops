# -*- coding: utf-8 -*-
import os
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Banquet.xml'
raw = open(p,'rb').read()
print('大小', len(raw))
txt=None
for enc in ('utf-16','utf-8'):
    try:
        c=raw.decode(enc)
        if enc=='utf-8' and '\x00' in c[:40]: continue
        txt=c; print('编码',enc); break
    except Exception: pass
ls = txt.splitlines()
print('行数', len(ls), '\n' + '='*80)
for i,l in enumerate(ls,1):
    print('%4d| %s' % (i, l[:400]))
