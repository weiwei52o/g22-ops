# -*- coding: utf-8 -*-
"""Detail: data/ differences under GameServer64_ch1, grouped by subfolder."""
import os, re, csv
from collections import Counter

LIST = r'D:\g22\_tools\_orig_rar_list.txt'
LIVE = r'D:\g22\server_yd\server\GameServer64_ch1'

pat = re.compile(r'^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) \S+\s+(\d+)\s+(\d+)\s+(.+?)\s*$')
pkg = {}
with open(LIST, 'r', encoding='utf-8', errors='replace') as f:
    for line in f:
        m = pat.match(line.rstrip('\n'))
        if not m: continue
        date, size, comp, p = m.groups()
        p = p.replace('/', '\\')
        low = p.lower()
        if not low.startswith('server\\gameserver64_ch1\\data\\'): continue
        rel = p[len('server\\GameServer64_ch1\\'):]
        if '\ufffd' in rel or '?' in rel: continue
        pkg[rel.lower()] = (rel, int(size), date)

live = {}
for root, dirs, files in os.walk(LIVE):
    for fn in files:
        full = os.path.join(root, fn)
        rel = os.path.relpath(full, LIVE)
        if not rel.lower().startswith('data\\'): continue
        try: st = os.stat(full)
        except OSError: continue
        live[rel.lower()] = (rel, st.st_size, st.st_mtime)

print('pkg data files:', len(pkg), 'live data files:', len(live))

missing = [(rel, size, date) for k,(rel,size,date) in pkg.items() if k not in live]
extra   = [(rel, size, mt) for k,(rel,size,mt) in live.items() if k not in pkg]
print('missing:', len(missing), 'extra:', len(extra))

def grp(rel):
    parts = rel.split('\\')
    return '\\'.join(parts[:3]) if len(parts) >= 3 else rel

print('\n--- MISSING (package has, we do not) by folder ---')
for k,v in Counter(grp(r) for r,s,d in missing).most_common(30):
    print(f'{v:6d}  {k}')
print('\n--- EXTRA (we have, package does not) by folder ---')
for k,v in Counter(grp(r) for r,s,d in extra).most_common(30):
    print(f'{v:6d}  {k}')

with open(r'D:\g22\_tools\_audit\data_missing.csv','w',encoding='utf-8-sig',newline='') as f:
    cw=csv.writer(f); cw.writerow(['包里有_现网没有','包内大小','包内日期']); cw.writerows(sorted(missing))
with open(r'D:\g22\_tools\_audit\data_extra.csv','w',encoding='utf-8-sig',newline='') as f:
    cw=csv.writer(f); cw.writerow(['现网多出','大小','修改时间']); cw.writerows(sorted(extra))

print('\n--- sample missing (first 40) ---')
for rel,s,d in sorted(missing)[:40]:
    print(f'  {rel}  {s}  {d}')
print('\n--- sample extra (first 40) ---')
for rel,s,mt in sorted(extra)[:40]:
    print(f'  {rel}  {s}')
