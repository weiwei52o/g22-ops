# -*- coding: utf-8 -*-
"""Compare live client tree with G20 client listing."""
import os, re

LIST = r'D:\g22\_tools\_g20_client_list.txt'
LIVE = r'D:\MabinogiPotato'
pat = re.compile(r'^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}) (\S{5})\s+(\d+)\s+(\d+)\s+(.+?)\s*$')

g20 = {}
for line in open(LIST, encoding='utf-8', errors='replace'):
    m = pat.match(line.rstrip('\n'))
    if not m:
        continue
    date, attr, size, comp, p = m.groups()
    if 'D' in attr:
        continue
    p = p.replace('/', '\\')
    if not p.lower().startswith('02_client\\'):
        continue
    rel = p[len('02_CLIENT\\'):]
    if '\ufffd' in rel or '?' in rel:
        continue
    g20[rel.lower()] = (rel, int(size), date)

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

print('G20 client files:', len(g20))
print('live client files:', len(live))

same = [k for k in g20 if k in live]
size_same = [k for k in same if g20[k][1] == live[k][1]]
only_g20 = [g20[k][0] for k in g20 if k not in live]
only_live = [live[k][0] for k in live if k not in g20]

print('both:', len(same), ' size identical:', len(size_same))
print('only in G20 client:', len(only_g20))
print('only in live client:', len(only_live))

print('\n--- only in G20 (我们没了) 前 30 ---')
for x in sorted(only_g20)[:30]:
    print('  ', x)
print('\n--- only in live (我们多出来的) 前 40 ---')
for x in sorted(only_live)[:40]:
    print('  ', x)

from collections import Counter
def top(p):
    parts = p.split('\\')
    return parts[0] if len(parts) > 1 else '(root)'
print('\n--- live extra by top folder ---')
for k, v in Counter(top(x) for x in only_live).most_common(15):
    print(f'{v:6d}  {k}')
print('\n--- size differs (both exist) 前 30 ---')
for k in sorted(same):
    if g20[k][1] != live[k][1]:
        print(f'   {live[k][0]}  g20={g20[k][1]} live={live[k][1]}')
