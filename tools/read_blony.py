# -*- coding: utf-8 -*-
import os
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\script\Korea\NPC\Variable\record_book_blony.mint'
raw = open(p,'rb').read()
print('大小', len(raw), '前4字节', raw[:4])
txt=None
for enc in ('utf-16','utf-8','utf-16-le'):
    try:
        c = raw.decode(enc)
        if enc in ('utf-8',) and '\x00' in c[:40]: continue
        txt = c; print('编码', enc); break
    except Exception: pass
if txt:
    # 打印行数与关键行
    ls = txt.splitlines()
    print('行数', len(ls))
    print('='*70)
    for i,l in enumerate(ls,1):
        s=l.strip()
        if not s: continue
        low=s.lower()
        if any(k in low for k in ('gainexp','exp','region','pulse','ontime','timer','5000','second','minute','ontalk','onlogin')):
            print('%4d| %s' % (i, s[:200]))
    print('='*70)
    print('--- 全文前 80 行 ---')
    for i,l in enumerate(ls[:80],1):
        print('%4d| %s' % (i, l[:200]))
