# -*- coding: utf-8 -*-
import os

BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'


def load(p):
    raw = open(p, 'rb').read()
    for enc in ('utf-16', 'utf-8'):
        try:
            c = raw.decode(enc)
            if enc == 'utf-8' and '\x00' in c[:40]:
                continue
            return c
        except Exception:
            pass
    return None


p = os.path.join(BASE, 'local', 'script', 'npc.china.txt')
t = load(p)
print('npc.china.txt 大小', os.path.getsize(p))
print('=== 含「王城宴会」的行 ===')
for i, l in enumerate(t.splitlines(), 1):
    if '王城宴会' in l or ('宴会' in l and len(l) < 400):
        print('%5d| %s' % (i, l.strip()[:380]))
