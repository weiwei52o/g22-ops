import csv, re, collections
rows=list(csv.DictReader(open(r'D:\g22\_tools\_webshop_products.csv',encoding='utf-8-sig')))
def load(p,enc):
    t=open(p,'rb').read().decode(enc,'ignore'); d={}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>',t):
        a=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(1)))
        if a.get('ID'): d[a['ID']]=a
    return d
cli=load(r'D:\G22_DIAG\_pack1_db_itemdb.xml','utf-8')
miss=collections.Counter(); tot=collections.Counter()
for r in rows:
    t=r['type']; tot[t]+=1
    if r['classid'].strip() not in cli: miss[t]+=1
for t in sorted(tot): print('type',t,'总',tot[t],'缺id',miss[t])
print()
print('--- 非宠物类(type!=3) 且缺 id 的商品 ---')
n=0
for r in rows:
    if r['type']=='3': continue
    if r['classid'].strip() not in cli:
        n+=1
        if n<=40: print('   ',r['salecode'],r['classid'],r['name'].strip(),'type=',r['type'],'state=',r['state'],'price=',r['price'])
print('合计',n)
print()
print('--- 已售出但缺id的商品(订单里出现过) ---')
# 读订单 classid 列表
import subprocess