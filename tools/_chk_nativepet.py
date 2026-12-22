# -*- coding: utf-8 -*-
import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
txt = open(p, 'rb').read().decode('utf-8')
items = {}
for m in re.finditer(r'<Mabi_Item\b([^>]*?)/>', txt):
    a = m.group(1)
    g = re.search(r'\bID="(\d+)"', a)
    if g: items[int(g.group(1))] = a

def f(a,k):
    m = re.search(r'\b%s="([^"]*)"' % k, a)
    return m.group(1) if m else '-'

print("=== 已成功建出宠物的那批商品 classid（探原生通道）===")
for t in [490266, 490053, 490024, 490073, 430103, 260017]:
    a = items.get(t)
    if not a: print(f"  {t}: 物品不存在"); continue
    print(f"  {t}: Cat={f(a,'Category')}\n        XML={f(a,'XML')[:80]}  Name={f(a,'Text_Name1')}")

print("\n=== 对照：93881 / 94132 / 94135 / 94138 / 93851 ===")
for t in [93881, 94132, 94135, 94138, 93851]:
    a = items.get(t)
    if not a: print(f"  {t}: 物品不存在"); continue
    print(f"  {t}: Cat={f(a,'Category')}\n        XML={f(a,'XML')[:80]}")