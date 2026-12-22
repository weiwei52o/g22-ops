# -*- coding: utf-8 -*-
import re
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Skill\SkillInfo.xml'
t = open(p, encoding='utf-16').read()
lines = t.splitlines()
print('总行', len(lines))
print('=== 前 30 行 ===')
for i, l in enumerate(lines[:30]):
    print(i, repr(l[:200]))

print('=== 含 10004 的行 ===')
for i, l in enumerate(lines):
    if '10004' in l:
        print(i, repr(l[:400]))
