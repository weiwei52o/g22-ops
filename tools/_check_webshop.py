import csv, re, collections
rows=list(csv.DictReader(open(r'D:\g22\_tools\_webshop_products.csv',encoding='utf-8-sig')))
print('商品数',len(rows))
def load(p,enc):
    t=open(p,'rb').read().decode(enc,'ignore'); d={}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>',t):
        a=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(1)))
        if a.get('ID'): d[a['ID']]=a
    return d
cli=load(r'D:\G22_DIAG\_pack1_db_itemdb.xml','utf-8')
sv=load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml','utf-8-sig')
miss=[r for r in rows if r['classid'].strip() not in cli]
print('classid 客户端不存在:',len(miss))
for r in miss[:50]: print('   ',r['salecode'],r['classid'],r['name'].strip(),'type=',r['type'],'state=',r['state'],'price=',r['price'])
print('state 分布',collections.Counter(r['state'] for r in rows))
print('type 分布',collections.Counter(r['type'] for r in rows))
# price<=0
bad=[r for r in rows if (r['price'] or '0').strip() in ('0','')]
print('price<=0:',len(bad))
# 重复 salecode
dup=[k for k,v in collections.Counter(r['salecode'] for r in rows).items() if v>1]
print('重复 salecode:',dup[:10],len(dup))