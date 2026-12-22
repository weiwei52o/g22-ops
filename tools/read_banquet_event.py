# -*- coding: utf-8 -*-
import os
BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'
def load(p):
    raw=open(p,'rb').read()
    for enc in ('utf-16','utf-8'):
        try:
            c=raw.decode(enc)
            if enc=='utf-8' and '\x00' in c[:40]: continue
            return c
        except Exception: pass
    return None
# banquet_event.mint 全文
p = os.path.join(BASE,'script','Event','banquet_event.mint')
t = load(p)
print('=== banquet_event.mint (%d 字节) ===' % os.path.getsize(p))
for i,l in enumerate(t.splitlines(),1):
    print('%3d| %s' % (i, l[:220]))
print()
# game_event.mint 中 gfG16BanquetRenewal 上下文
p = os.path.join(BASE,'script','Event','game_event.mint')
t = load(p)
print('=== game_event.mint 中含 gfG16BanquetRenewal 的上下文 ===')
ls = t.splitlines()
for i,l in enumerate(ls):
    if 'gfG16BanquetRenewal' in l:
        for j in range(max(0,i-6), min(len(ls), i+8)):
            print('%4d| %s' % (j+1, ls[j][:220]))
        print('-'*60)
print()
# BasicEventList 中相关
p = os.path.join(BASE,'db','BasicEventList.xml')
t = load(p)
print('=== BasicEventList.xml 中含 Banquet 的行 ===')
for i,l in enumerate(t.splitlines(),1):
    if 'Banquet' in l or 'banquet' in l:
        print('%4d| %s' % (i, l.strip()[:260]))
