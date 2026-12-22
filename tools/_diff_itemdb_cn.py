# -*- coding: utf-8 -*-
"""对比 本机客户端 ItemDB.china.txt（有汉化）与 更新站母本（韩文），统计汉化丢失规模。"""
import re, sys

LOCAL = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'
UPD   = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'

hangul = re.compile(r'[\uAC00-\uD7A3\u1100-\u11FF\u3130-\u318F]')

def load(p):
    d = {}
    order = []
    with open(p, 'r', encoding='utf-8-sig', errors='replace') as f:
        for line in f:
            line = line.rstrip('\r\n')
            if not line:
                continue
            k, _, v = line.partition('\t')
            d[k] = v
            order.append(k)
    return d, order

L, Lo = load(LOCAL)
U, Uo = load(UPD)
print('本机行', len(L), '更新站行', len(U))

# 更新站里是韩文、本机是中文（含汉字且无韩文）的键
fix = []
for k, uv in U.items():
    if not hangul.search(uv):
        continue
    lv = L.get(k)
    if lv and not hangul.search(lv) and re.search(r'[\u4e00-\u9fff]', lv):
        fix.append((k, lv, uv))

print('更新站韩文但本机已有中文的键：', len(fix))
for k, lv, uv in fix[:30]:
    print(f'  {k}\t本机={lv[:40]}\t更新站={uv[:40]}')

# 仅统计：更新站里仍是韩文的键数
korean_only = sum(1 for v in U.values() if hangul.search(v))
print('更新站仍是韩文的键：', korean_only)