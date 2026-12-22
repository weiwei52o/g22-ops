import csv, re, os

rows = list(csv.DictReader(open(r'D:\g22\_tools\_webshop_products.csv', encoding='utf-8-sig')))
itemdb = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
items = {}
for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/>', itemdb):
    a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
    items[a.get('ID')] = a

# 收集所有 .mint 文件名（不含扩展名）
mint = set()
sc = r'D:\g22\_newshop\server\GameServer64_ch1\data\script'
for dirpath, _, fs in os.walk(sc):
    for fn in fs:
        if fn.endswith('.mint'):
            mint.add(fn[:-5].lower())

prob = []
for r in rows:
    if r['type'] not in ('4', '6', '7', '8'):
        continue
    cid = r['classid'].strip()
    it = items.get(cid)
    if not it:
        continue
    cat = it.get('Category', '')
    if 'script' in cat:
        if ('item' + cid).lower() not in mint:
            prob.append((r['salecode'], cid, r['name'].strip(), cat[:60], 'state=' + r['state']))
print('商城"脚本类"商品数检查完成，缺脚本的:', len(prob))
for p in prob:
    print('   ', p)