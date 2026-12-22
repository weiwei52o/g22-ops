# -*- coding: utf-8 -*-
import re
p = r"D:\MabinogiPotato\data\local\xml\ItemDB.china.txt"
t = open(p, encoding='utf-8-sig', errors='ignore').read()
ids = re.findall(r'(?m)^(\d+)\t', t)
print('条目', len(ids), 'max', max(int(i) for i in ids), 'min', min(int(i) for i in ids))
hits = [i for i in ids if int(i) >= 94000 and int(i) <= 94600]
print('94000-94600 区间条目数', len(hits))
# 搜含“召唤口哨”的行
for m in re.finditer(r'(?m)^(\d+)\t([^\t\n]*召唤口哨[^\t\n]*)', t):
    print('W', m.group(1), m.group(2))
    if int(m.group(1)) > 94600:
        break
