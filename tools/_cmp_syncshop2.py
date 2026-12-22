# -*- coding: utf-8 -*-
import re, collections
def load(p): return open(p,'rb').read().decode('utf-8-sig',errors='replace')
sids=set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',load(r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml')))
raw=open(r'D:\g22\_origshop\_cmp\sync_products2.txt',encoding='utf-8',errors='replace').read()
rows=[]
for line in raw.splitlines():
    p=[x.strip() for x in line.split('|')]
    if len(p)>=3 and p[0].isdigit(): rows.append((int(p[0]),p[1],p[2]))
miss=[r for r in rows if r[0] not in sids]
print('上架 %d，缺定义 %d'%(len(rows),len(miss)))
c=collections.Counter(r[1] for r in miss)
print('缺失按 ItemType:',dict(c))
for t in sorted(c):
    ex=[r for r in miss if r[1]==t][:12]
    print(' ItemType=%s 示例:'%t, ex)
print()
print('缺定义且 ItemType!=2 的全部:')
for r in miss:
    if r[1]!='2': print('  ',r)
