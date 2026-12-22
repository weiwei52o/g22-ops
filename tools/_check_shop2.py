import csv, re, os, collections
rows = list(csv.DictReader(open(r'D:\g22\_tools\_shop_products.csv', encoding='utf-8-sig')))

def load(p, enc):
    if not os.path.exists(p): return {}
    t = open(p, 'rb').read().decode(enc, 'ignore')
    d = {}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>', t):
        a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
        i = a.get('ID')
        if i: d[i] = a
    return d

sources = {
 'pack1(UTF8)': (r'D:\G22_DIAG\_pack1_db_itemdb.xml', 'utf-8'),
 'pack_db(UTF16)': (r'D:\G22_DIAG\_pack_db_itemdb.xml', 'utf-16'),
 'pack470(UTF16)': (r'D:\G22_DIAG\_pack470_itemdb.xml', 'utf-16'),
 'server': (r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'utf-8-sig'),
}
data = {}
for k, (p, e) in sources.items():
    data[k] = load(p, e)
    print(k, len(data[k]))

missing = []
for r in rows:
    cid = r['classid'].strip()
    found = [k for k in data if cid in data[k]]
    if not found:
        missing.append(r)
print('三份客户端都没有的 classid 商品数:', len(missing))
for r in missing:
    print('   ', r['salecode'], r['classid'], r['name'].strip(), 'price=', r['price'])
# 对存在的，比对名称
print('--- 名称可能不符的（客户端名与商品名差异大）---')
cnt = 0
for r in rows:
    cid = r['classid'].strip()
    for k in ('pack1(UTF8)', 'pack470(UTF16)', 'pack_db(UTF16)'):
        if cid in data[k]:
            a = data[k][cid]
            print('   ', r['salecode'], cid, '|', r['name'].strip(), '| Name1=', a.get('Text_Name1'), '| Icon=', a.get('File_InvImage'))
            cnt += 1
            break
print('匹配到的商品数', cnt)