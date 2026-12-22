# -*- coding: utf-8 -*-
"""Compare live G22 server tree against the pristine server package listing."""
import os, re, csv, sys

LIST = r'D:\g22\_tools\_orig_rar_list.txt'
LIVE = r'D:\g22\server_yd\server'
OUT  = r'D:\g22\_tools\_audit'

os.makedirs(OUT, exist_ok=True)

pat = re.compile(r'^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) \S+\s+(\d+)\s+(\d+)\s+(.+?)\s*$')

pkg = {}
garbled = 0
with open(LIST, 'r', encoding='utf-8', errors='replace') as f:
    for line in f:
        m = pat.match(line.rstrip('\n'))
        if not m:
            continue
        date, size, comp, path = m.groups()
        path = path.replace('/', '\\')
        if not path.lower().startswith('server\\'):
            continue
        rel = path[len('server\\'):]
        # skip obviously garbled names (replacement char / lone '?')
        if '\ufffd' in rel or rel.count('?') > 0:
            garbled += 1
            continue
        pkg[rel.lower()] = (rel, int(size), date)

print('pkg files:', len(pkg), 'garbled skipped:', garbled)

live = {}
for root, dirs, files in os.walk(LIVE):
    for fn in files:
        full = os.path.join(root, fn)
        rel = os.path.relpath(full, LIVE)
        try:
            st = os.stat(full)
        except OSError:
            continue
        live[rel.lower()] = (rel, st.st_size, st.st_mtime)

print('live files:', len(live))

missing, extra, sdiff = [], [], []
for k, (rel, size, date) in pkg.items():
    if k not in live:
        missing.append((rel, size, date))
    else:
        if live[k][1] != size:
            sdiff.append((rel, size, live[k][1], date))

for k, (rel, size, mt) in live.items():
    if k not in pkg:
        extra.append((rel, size, mt))

def w(name, header, rows):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8-sig', newline='') as f:
        cw = csv.writer(f)
        cw.writerow(header)
        cw.writerows(rows)

w('server_missing.csv', ['包里有_现网没有_路径', '包内大小', '包内日期'], sorted(missing))
w('server_extra.csv', ['现网多出_路径', '大小', '修改时间'], sorted(extra))
w('server_sizediff.csv', ['路径', '包内大小', '现网大小', '包内日期'], sorted(sdiff))

print('missing:', len(missing))
print('extra  :', len(extra))
print('size!= :', len(sdiff))

# top-level breakdown for extras
from collections import Counter
c = Counter()
for rel, size, mt in extra:
    top = rel.split('\\')[0]
    c[top] += 1
print('\n--- extra by top folder ---')
for k, v in c.most_common(25):
    print(f'{v:7d}  {k}')

c2 = Counter()
for rel, size, date in missing:
    top = rel.split('\\')[0]
    c2[top] += 1
print('\n--- missing by top folder ---')
for k, v in c2.most_common(25):
    print(f'{v:7d}  {k}')
