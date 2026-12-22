# -*- coding: utf-8 -*-
import re, collections
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Race.xml"
txt = open(p, 'rb').read().decode('utf-8', errors='replace')

ids = [int(m.group(1)) for m in re.finditer(r'<Race\b[^>]*?\bID\s*=\s*"(\d+)"', txt)]
print("Race 条目数:", len(ids))
pref = collections.Counter(str(i)[:3] for i in ids)
print("ID 前缀分布(前3位) TOP15:", pref.most_common(15))
print("\n73xxxx 段收盘:", [i for i in ids if 730000 <= i < 740000][:40])
print("73 开头全部:", sorted([i for i in ids if str(i).startswith('73')])[:60])

print("\n=== 含 Partner 字样的 Race 条目 ===")
cnt = 0
for m in re.finditer(r'<Race\b([^>]*?)>', txt):
    a = m.group(1)
    if 'art' in a and 'Partner' in a:
        print("  ", a[:300].replace('\n',' ').replace('\t',' '))
        cnt += 1
        if cnt >= 12: break
print("命中:", cnt)