import csv, re, os, collections
rows = list(csv.DictReader(open(r'D:\g22\_tools\_shop_products.csv', encoding='utf-8-sig')))
print('商品数', len(rows))

def load(p, enc):
    t = open(p, 'rb').read().decode(enc)
    d = {}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>', t):
        a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
        i = a.get('ID')
        if i: d[i] = a
    return d

client = load(r'D:\G22_DIAG\_pack1_db_itemdb.xml', 'utf-8') if os.path.exists(r'D:\G22_DIAG\_pack1_db_itemdb.xml') else {}
print('客户端(pack1)条目', len(client))
server = load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'utf-8-sig')
print('服务端条目', len(server))

miss_c = []; miss_s = []
for r in rows:
    cid = r['classid'].strip()
    if cid not in client: miss_c.append(r)
    if cid not in server: miss_s.append(r)
print('客户端缺失 classid 商品数', len(miss_c))
for r in miss_c[:40]:
    print('   ', r['salecode'], r['classid'], r['name'], 'state=', r['state'])
print('服务端缺失 classid 商品数', len(miss_s))
for r in miss_s[:40]:
    print('   ', r['salecode'], r['classid'], r['name'], 'state=', r['state'])

# 下架/异常
print('--- state 分布 ---', collections.Counter(r['state'] for r in rows))
# 重名/重复 classid
dup = [k for k, v in collections.Counter(r['classid'] for r in rows).items() if v > 1]
print('重复 classid:', dup)
for d in dup:
    for r in rows:
        if r['classid'] == d: print('   ', r['salecode'], r['classid'], r['name'], r['price'], 'state=', r['state'])
# 价格为0或异常
print('--- price<=0 ---')
for r in rows:
    try: p = int(r['price'])
    except: p = -1
    if p <= 0: print('   ', r['salecode'], r['classid'], r['name'], r['price'], 'state=', r['state'])
print('--- 名称含 ??? 或乱码 ---')
for r in rows:
    if '?' in r['name'] or '\ufffd' in r['name']: print('   ', r['salecode'], r['classid'], repr(r['name']))