import re, collections
def load(p, enc):
    t=open(p,'rb').read().decode(enc,'ignore')
    d={}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>',t):
        a=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(1)))
        if a.get('ID'): d[a['ID']]=a
    return d
cli=load(r'D:\G22_DIAG\_pack1_db_itemdb.xml','utf-8')
sv=load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml','utf-8-sig')
for k in ('Bundle_Max','Category','Attr_ActionFlag','DB_StoreType'):
    d=[i for i in sv if i in cli and sv[i].get(k)!=cli[i].get(k)]
    print(k,'不一致数:',len(d), d[:10])
# Bundle_Max 差异里，筛出"服务端更小"的（会导致堆叠受限）
small=[]
for i in sv:
    if i not in cli: continue
    try:
        a=int(sv[i].get('Bundle_Max') or 0); b=int(cli[i].get('Bundle_Max') or 0)
    except: continue
    if a and b and a<b: small.append((i,a,b))
print('服务端堆叠上限小于客户端的物品数:',len(small), small[:10])