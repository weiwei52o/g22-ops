# -*- coding: utf-8 -*-
import re, collections, os

CANDS = [r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml",
         r"D:\g22\_tools\_extract\petracedesc.xml"]
for p in CANDS:
    if not os.path.exists(p):
        continue
    raw = open(p, 'rb').read()
    for enc in ('utf-16', 'utf-8-sig', 'utf-8'):
        try:
            t = raw.decode(enc); break
        except Exception:
            t = None
    if t is None:
        print(p, 'decode fail'); continue
    ids = re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', t)
    print('==', p, 'len', len(t), 'pet count', len(ids))
    print('   位数分布', collections.Counter(len(i) for i in ids))
    for probe in ('94457', '85677', '91526'):
        m = re.search(r'<Pet\s+[^>]*ID\s*=\s*"%s"[^>]*/>' % probe, t)
        print('   ', probe, 'found' if m else 'miss', (m.group(0)[:160] if m else ''))
