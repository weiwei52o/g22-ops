# -*- coding: utf-8 -*-
import re
def load(p):
    return open(p,'rb').read().decode('utf-8-sig',errors='replace')
srv=load(r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml')
sids=set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',srv))
raw=open(r'D:\g22\_origshop\_cmp\sync_products.txt',encoding='utf-8',errors='replace').read()
rows=[]
for line in raw.splitlines():
    p=[x.strip() for x in line.split('|')]
    if len(p)>=3 and p[0].isdigit():
        rows.append((int(p[0]),p[1],p[2]))
print('商品行数',len(rows))
on=[r for r in rows if r[1]=='1']
print('上架(state=1)',len(on))
miss=[r for r in on if r[0] not in sids]
print('上架但 itemdb.xml 无定义',len(miss))
for m in miss[:40]: print('  ',m)
