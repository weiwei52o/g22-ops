# -*- coding: utf-8 -*-
"""多策略试算：不同放大范围下，压缩后大小能否塞进 321,800 B 槽位。"""
import re, zlib

src = r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'
raw = open(src, 'rb').read()
t = raw.decode('utf-16')
lines = t.splitlines(keepends=True)

num = r'([0-9]+(?:\.[0-9]+)?)'
pat = re.compile(r'add\(\s*' + num + r'\s*,\s*' + num)

def same_len(v_str, factor):
    L = len(v_str)
    v = float(v_str)
    target = v * factor
    if '.' in v_str:
        dec = len(v_str.split('.')[1])
        for f in (1.0, 0.98, 0.95, 0.92, 0.9, 0.88, 0.85):
            s = f'{target*f:.{dec}f}'
            if len(s) == L and float(s) > v:
                return s
        return None
    for delta in range(0, 40):
        for cand in (target + delta, target - delta):
            i = int(round(cand))
            s = str(i)
            if len(s) == L and i > v:
                return s
    return None

def build(factor, max_count):
    out = []
    for l in lines:
        if 'add(' not in l:
            out.append(l); continue
        def rep(m):
            a, b = m.group(1), m.group(2)
            if int(float(b)) > max_count:
                return m.group(0)
            na = same_len(a, factor)
            if na is None:
                return m.group(0)
            return m.group(0).replace('add(' + a, 'add(' + na, 1).replace('add( ' + a, 'add( ' + na, 1)
        out.append(pat.sub(rep, l))
    return ''.join(out).encode('utf-16')

for factor, mc in [(1.34, 8), (1.34, 16), (1.34, 24), (1.5, 8), (1.5, 16), (1.34, 40), (1.34, 100)]:
    b = build(factor, mc)
    c = zlib.compress(b, 9)
    print(f'放大 {factor} 倍 / 次数<={mc}: 文件 {len(b)} B, 压缩 {len(c)} B, 塞得进={len(c)<=321800}')
