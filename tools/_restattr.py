# -*- coding: utf-8 -*-
import re
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\Skill\SkillInfo.xml'
t = open(p, encoding='utf-16').read()
lines = t.splitlines()
for line in lines:
    if 'SkillID="10004"' in line:
        print('=== 10004 Rest 全属性 ===')
        for m in re.finditer(r'([A-Za-z_]+)="([^"]*)"', line):
            print(f'  {m.group(1)} = {m.group(2)}')
        break

# 对比篝火 10008 / 采集 10010
for sid in ['10008', '10010']:
    for line in lines:
        if f'SkillID="{sid}"' in line:
            print(f'=== {sid} ===')
            for m in re.finditer(r'(MaxLevel|MaxRank|Rank|SkillLevel)="([^"]*)"', line):
                print(f'  {m.group(1)} = {m.group(2)}')
            break
