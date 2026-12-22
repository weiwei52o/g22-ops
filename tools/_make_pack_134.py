# -*- coding: utf-8 -*-
"""1.3.4：重建包，包内四张宠物表一起删掉 33000-33101 这 102 条空壳（四表一致）。"""
import sys, os, shutil, time, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

MASTER = r'D:\MabinogiPotato\package\470_SQ.pack'
ts = time.strftime('%Y%m%d_%H%M%S')
bak = MASTER + '.bak_132_' + ts
print('备份当前包 ->', bak, os.path.getsize(MASTER)); shutil.copy2(MASTER, bak)

D = r'D:\MabinogiPotato\data\db\pet'
JOBS = [
    (r'db\pet\petracedesc.xml',        os.path.join(D, 'PetRaceDesc.xml')),
    (r'db\pet\petagetable.xml',        os.path.join(D, 'PetAgeTable.xml')),
    (r'db\pet\petskilltable.xml',      os.path.join(D, 'PetSkillTable.xml')),
    (r'db\pet\petgenerationtable.xml', os.path.join(D, 'PetGenerationTable.xml')),
]

cur = MASTER
for i, (entry, src) in enumerate(JOBS, 1):
    content = open(src, 'rb').read()
    pk = pp.read_pack(cur)
    out = MASTER + '.step%d' % i
    info = pp.build(pk, entry, content, out)
    print('step%d %s <- %s (%d B) -> %d B' % (i, entry, os.path.basename(src), len(content), os.path.getsize(out)), flush=True)
    if cur != MASTER:
        os.remove(cur)
    cur = out

raw = open(cur, 'rb').read()
print('新包', len(raw), hashlib.sha256(raw).hexdigest())
open(r'D:\g22\_tools\_pack134_new.txt', 'w').write('%d %s %s\n' % (len(raw), hashlib.sha256(raw).hexdigest(), cur))
