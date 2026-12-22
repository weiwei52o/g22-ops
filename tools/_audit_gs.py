# -*- coding: utf-8 -*-
"""Narrow audit: server data\\db + config vs package; report only gameplay data layer."""
import os, re, csv

LIST = r'D:\g22\_tools\_orig_rar_list.txt'
LIVE = r'D:\g22\server_yd\server'
OUT  = r'D:\g22\_tools\_audit'
os.makedirs(OUT, exist_ok=True)

pat = re.compile(r'^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) \S+\s+(\d+)\s+(\d+)\s+(.+?)\s*$')

# collect package entries only under GameServer64_ch1
pkg = {}
with open(LIST, 'r', encoding='utf-8', errors='replace') as f:
    for line in f:
        m = pat.match(line.rstrip('\n'))
        if not m:
            continue
        date, size, comp, path = m.groups()
        p = path.replace('/', '\\')
        low = p.lower()
        if not low.startswith('server\\gameserver64_ch1\\'):
            continue
        rel = p[len('server\\'):]
        if '\ufffd' in rel or '?' in rel:
            continue
        pkg[rel.lower()] = (rel, int(size), date)

print('package GameServer64_ch1 files:', len(pkg))

base = os.path.join(LIVE, 'GameServer64_ch1')
live = {}
for root, dirs, files in os.walk(base):
    for fn in files:
        full = os.path.join(root, fn)
        rel = 'GameServer64_ch1\\' + os.path.relpath(full, base)
        try:
            st = os.stat(full)
        except OSError:
            continue
        live[rel.lower()] = (rel, st.st_size, st.st_mtime)

print('live GameServer64_ch1 files:', len(live))

def top_category(rel):
    parts = rel.split('\\')
    if len(parts) >= 3 and parts[2].lower() == 'data':
        if len(parts) >= 4:
            return 'data\\' + parts[3].lower()
        return 'data'
    if len(parts) >= 2 and parts[1].lower() == 'log':
        return 'Log'
    return parts[1] if len(parts) > 1 else '(root)'

from collections import Counter
missing = [(rel, size, date) for k, (rel, size, date) in pkg.items() if k not in live]
extra = [(rel, size, mt) for k, (rel, size, mt) in live.items() if k not in pkg]
sdiff = []
for k, (rel, size, date) in pkg.items():
    if k in live and live[k][1] != size:
        sdiff.append((rel, size, live[k][1], date))

print('missing:', len(missing), ' extra:', len(extra), ' sizediff:', len(sdiff))

def w(name, header, rows):
    with open(os.path.join(OUT, name), 'w', encoding='utf-8-sig', newline='') as f:
        cw = csv.writer(f); cw.writerow(header); cw.writerows(rows)

w('gs_missing.csv', ['包里有_现网没有', '包内大小', '包内日期'], sorted(missing))
w('gs_extra.csv', ['现网多出', '大小', '修改时间'], sorted(extra))
w('gs_sizediff.csv', ['路径', '包内大小', '现网大小', '包内日期'], sorted(sdiff))

print('\n--- missing by data subfolder ---')
c = Counter(top_category(r) for r, s, d in missing)
for k, v in c.most_common(20):
    print(f'{v:6d}  {k}')
print('\n--- extra by data subfolder ---')
c = Counter(top_category(r) for r, s, d in extra)
for k, v in c.most_common(20):
    print(f'{v:6d}  {k}')

print('\n--- sizediff (all) ---')
for rel, ps, ls, d in sorted(sdiff):
    if '\\log\\' in rel.lower():
        continue
    print(f'  {rel}  pkg={ps} live={ls}  pkgdate={d}')
