import re, os
p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\NpcInfo.xml'
raw = open(p, 'rb').read()
for enc in ('utf-8-sig', 'utf-16', 'cp949'):
    try:
        t = raw.decode(enc); print('enc', enc); break
    except Exception:
        continue
blocks = re.findall(r'<NpcInfo\b.*?(?:/>|</NpcInfo>)', t, re.S)
print('块数', len(blocks))
from collections import defaultdict
byid = defaultdict(list)
for b in blocks:
    m = re.search(r'\bID="(\d+)"', b)
    if m: byid[m.group(1)].append(b)
for i in ('1145', '7224'):
    print('=====', i, len(byid[i]), '次')
    for b in byid[i]:
        print('   ', ' '.join(b.split())[:400])
    print('   完全相同:', len(set(byid[i])) == 1)