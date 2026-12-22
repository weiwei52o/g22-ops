# -*- coding: utf-8 -*-
import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml"
txt = open(p, 'rb').read().decode('utf-8')
items = {}
for m in re.finditer(r'<Mabi_Item\b([^>]*?)/>', txt):
    a = m.group(1)
    g = re.search(r'\bID="(\d+)"', a)
    if g: items[int(g.group(1))] = a
print("物品总数:", len(items))

def show(tid):
    a = items.get(tid)
    if not a:
        print(f"  ID={tid}: 【不存在】")
        return
    def f(k):
        m = re.search(r'\b%s="([^"]*)"' % k, a)
        return m.group(1) if m else '-'
    print(f"  ID={tid}: Cat={f('Category')} | Name={f('Text_Name1')} | XML={f('XML')[:110]}")

print("=== 普通宠物商品 classid 是否存在于物品库 ===")
for t in [91921, 91730, 94001, 210002, 370002, 205001, 490017, 91241, 91242, 91808]:
    show(t)
print("=== 空壳脚本物品 ===")
for t in [93752, 93753, 93754, 93757, 93850, 93880, 93881, 93882, 93883, 93967]:
    show(t)