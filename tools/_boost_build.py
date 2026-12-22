# -*- coding: utf-8 -*-
"""生成"分值等长放大"版技能表：每行 add 分值 ×1.34，字符长度不变，文件大小不变。"""
import re, hashlib, os

src = r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt'
dst = r'D:\g22\_tools\SkillLevelDescription_boost.china.txt'

raw = open(src, 'rb').read()
t = raw.decode('utf-16')
lines = t.splitlines(keepends=True)

num = r'([0-9]+(?:\.[0-9]+)?)'
pat = re.compile(r'add\(\s*' + num + r'\s*,\s*' + num)

def make_same_len(v_str, factor=1.34):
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

changed = 0
failed = 0
out_lines = []
for l in lines:
    if 'add(' not in l:
        out_lines.append(l)
        continue
    def rep(m):
        global changed, failed
        a, b = m.group(1), m.group(2)
        na = make_same_len(a)
        if na is None:
            failed += 1
            return m.group(0)
        changed += 1
        return m.group(0).replace('add(' + a, 'add(' + na, 1).replace('add( ' + a, 'add( ' + na, 1)
    out_lines.append(pat.sub(rep, l))

new_t = ''.join(out_lines)
new_raw = new_t.encode('utf-16')
new_raw = b'\xff\xfe' + new_raw[2:] if new_raw[:2] == b'\xff\xfe' else new_raw

print('原大小', len(raw), '新大小', len(new_raw), '一致', len(raw) == len(new_raw))
print('改写项', changed, '未改写', failed)
open(dst, 'wb').write(new_raw)
print('输出', dst, os.path.getsize(dst))
print('原SHA', hashlib.sha256(raw).hexdigest()[:16].upper())
print('新SHA', hashlib.sha256(new_raw).hexdigest()[:16].upper())

# 校验：休息 42327 / 19161
for l in new_t.splitlines():
    if l.startswith('42327\t') or l.startswith('19161\t'):
        print(repr(l[:90]))
