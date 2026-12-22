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

p = os.path.join(BASE,'local','xml','BasicEventList.china.txt')
t = load(p)
ls = t.splitlines()
print('BasicEventList.china.txt 行数', len(ls))
print('前 5 行:')
for l in ls[:5]: print('   ', l[:200])
print()
print('含 485-490 数字的行:')
for i,l in enumerate(ls,1):
    parts = l.split('\t')
    if parts and parts[0].strip() in [str(x) for x in range(480,495)]:
        print('  %4d| %s' % (i, l[:300]))
print()
print('含「宴会」的行（全 local/xml）:')
dx = os.path.join(BASE,'local','xml')
for fn in sorted(os.listdir(dx)):
    if not fn.endswith('.txt'): continue
    tt = load(os.path.join(dx,fn))
    if not tt: continue
    for i,l in enumerate(tt.splitlines(),1):
        if '宴会' in l and len(l) < 300:
            print('  %s:%d| %s' % (fn, i, l[:240]))
