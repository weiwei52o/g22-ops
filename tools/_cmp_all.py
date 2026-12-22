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
diff=[]
for i,a in sv.items():
    c=cli.get(i)
    if not c: continue
    if (a.get('Inv_XSize'),a.get('Inv_YSize'))!=(c.get('Inv_XSize'),c.get('Inv_YSize')):
        diff.append((i,c.get('Inv_XSize'),c.get('Inv_YSize'),a.get('Inv_XSize'),a.get('Inv_YSize')))
print('格子尺寸不一致的物品数:',len(diff))
for d in diff[:30]: print('  ',d)
print('服务端独有(客户端无):',len([i for i in sv if i not in cli]))
print('客户端独有(服务端无):',len([i for i in cli if i not in sv]))