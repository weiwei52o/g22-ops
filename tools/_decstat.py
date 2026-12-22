# -*- coding: utf-8 -*-
import re
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'
t = open(p, encoding='utf-16').read()
lines = t.splitlines()

tot = 0
dec = 0
sub1 = 0
bad = []
per_line_short = 0

num = r'([0-9]+(?:\.[0-9]+)?)'
for l in lines:
    if 'add(' not in l:
        continue
    for m in re.finditer(r'add\(\s*' + num + r'\s*,\s*' + num, l):
        tot += 1
        v = float(m.group(1))
        if v != int(v):
            dec += 1
            if v < 1:
                sub1 += 1
    # 校验每行总分
    vals = re.findall(r'add\(\s*' + num + r'\s*,\s*' + num, l)
    if vals:
        s = 0.0
        for a, b in vals:
            s += float(a) * float(b)
        if s < 99.0:
            per_line_short += 1
            if len(bad) < 8:
                bad.append((l.split('\t')[0], round(s, 2), l[:80]))

print('add 总项数:', tot)
print('小数分值项:', dec, f'({dec*100//max(tot,1)}%)')
print('其中小于 1 分:', sub1)
print('整行总分 < 99 的行数:', per_line_short)
for x in bad:
    print('  样例', x)
