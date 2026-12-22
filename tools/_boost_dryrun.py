# -*- coding: utf-8 -*-
"""统计：把每个 add(分值, 次数) 的分值放大到 ~1.34 倍、且保持字符长度不变，可行性。"""
import re

p = r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'
t = open(p, encoding='utf-16').read()
lines = t.splitlines()

num = r'([0-9]+(?:\.[0-9]+)?)'
pat = re.compile(r'add\(\s*' + num + r'\s*,\s*' + num)

def make_same_len(v_str, factor):
    """返回等长的新数值字符串；无法等长则 None"""
    L = len(v_str)
    v = float(v_str)
    target = v * factor
    has_dot = '.' in v_str
    if has_dot:
        dec = len(v_str.split('.')[1])
        for cand in (target, target * 0.95, target * 0.9, target * 0.85):
            s = f'{cand:.{dec}f}'
            if len(s) == L:
                return s
        return None
    else:
        for delta in range(0, 30):
            for cand in (target + delta, target - delta):
                i = int(round(cand))
                s = str(i)
                if len(s) == L and i > 0:
                    return s
        s = '9' * L
        return s

ok = 0
fail = 0
fail_samples = []
row_short = 0
row_samples = []

for l in lines:
    if 'add(' not in l:
        continue
    total = 0.0
    all_ok = True
    for m in pat.finditer(l):
        a, b = m.group(1), m.group(2)
        na = make_same_len(a, 1.34)
        if na is None:
            all_ok = False
            if len(fail_samples) < 6:
                fail_samples.append((a, b))
        else:
            total += float(na) * float(b)
    if not all_ok:
        fail += 1
    else:
        ok += 1
        if total < 120:
            row_short += 1
            if len(row_samples) < 6:
                row_samples.append((l.split('\t')[0], round(total, 1), l[:70]))

print('可全部等长改写的行:', ok)
print('含无法等长项的行:', fail, fail_samples)
print('改后总分 <120 的行:', row_short)
for x in row_samples:
    print('   ', x)
