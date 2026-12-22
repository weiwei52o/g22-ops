# -*- coding: utf-8 -*-
import re

num = r'([0-9]+(?:\.[0-9]+)?)'
pat = re.compile(r'add\(\s*' + num + r'\s*,\s*' + num)

def stats(path, tag):
    t = open(path, encoding='utf-16').read()
    short = []
    total_rows = 0
    for l in t.splitlines():
        if 'add(' not in l:
            continue
        total_rows += 1
        s = sum(float(a) * float(b) for a, b in pat.findall(l))
        if s < 99.5:
            if len(short) < 10:
                short.append((l.split('\t')[0], round(s, 1), l[:60]))
    print(f'[{tag}] 修炼行 {total_rows}，总分<99.5 的行 {len(short)}')
    for x in short:
        print('   ', x)

stats(r'D:\g22\_tools\SkillLevelDescription_boost.china.txt', '新表')
stats(r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt', '旧表')
