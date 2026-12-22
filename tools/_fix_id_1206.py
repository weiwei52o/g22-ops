# -*- coding: utf-8 -*-
import io, json, re

def rw(p, fn):
    with open(p, 'rb') as f:
        raw = f.read()
    bom = raw.startswith(b'\xef\xbb\xbf')
    t = raw.decode('utf-8-sig')
    t2 = fn(t)
    if t2 != t:
        with open(p, 'wb') as f:
            if bom: f.write(b'\xef\xbb\xbf')
            f.write(t2.encode('utf-8'))
    return t2 != t

KEY = '1.5.55/1.5.56/1.5.57 三版发版'

# 02
p02 = r'D:\G22_PROJECT_MEMORY\02_历史工作总账.md'
def f02(t):
    out = []
    for line in t.split('\n'):
        if KEY in line and 'CHG-20261206-003' in line:
            line = line.replace('CHG-20261206-003', 'CHG-20261206-014')
        out.append(line)
    return '\n'.join(out)
print('02:', rw(p02, f02))

# 03
p03 = r'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
def f03(t):
    out = []
    for line in t.split('\n'):
        if KEY in line and 'CHG-20261206-003' in line:
            line = line.replace('CHG-20261206-003', 'CHG-20261206-014')
        out.append(line)
    return '\n'.join(out)
print('03:', rw(p03, f03))

# 每日日志
plog = r'D:\G22_PROJECT_MEMORY\每日工作日志\2026-12-06.md'
print('log:', rw(plog, f02))

# events.jsonl
pev = r'D:\G22_PROJECT_MEMORY\_registry\events.jsonl'
with open(pev, 'rb') as f:
    raw = f.read()
t = raw.decode('utf-8')
lines = t.split('\n')
n = 0
for i, line in enumerate(lines):
    if not line.strip():
        continue
    try:
        o = json.loads(line)
    except Exception:
        continue
    if o.get('id') == 'CHG-20261206-003' and KEY in o.get('title', ''):
        o['id'] = 'CHG-20261206-014'
        o['note'] = (o.get('note') or '') + ' | 编号手工修正为014：同日手工写入的007~013未进事件流，脚本自动分配的003与既有CHG-003撞号'
        lines[i] = json.dumps(o, ensure_ascii=False)
        n += 1
if n:
    with open(pev, 'wb') as f:
        f.write('\n'.join(lines).encode('utf-8'))
print('events 修正条数:', n)
