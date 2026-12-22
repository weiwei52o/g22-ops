import re
def load(p, enc):
    t=open(p,'rb').read().decode(enc,'ignore')
    d={}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>',t):
        a=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(1)))
        if a.get('ID'): d[a['ID']]=a
    return d
cli=load(r'D:\G22_DIAG\_pack1_db_itemdb.xml','utf-8')
sv=load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml','utf-8-sig')
h=load(r'D:\g22\_newshop\server\GameServer64_house\data\db\itemdb.xml','utf-8-sig')
ids=['92393','92394','92395','92396','93848','93849','60010031','50100950','50002010','50100040','50100039','2070']
print('%-10s %-10s %-10s %-10s %-28s'%('ID','客户端XY','ch1 XY','house XY','客户端Category'))
for i in ids:
    c=cli.get(i); s=sv.get(i); hh=h.get(i)
    f=lambda a,k: (a or {}).get(k,'-')
    print('%-10s %-10s %-10s %-10s %-28s'%(i,
        '%sx%s'%(f(c,'Inv_XSize'),f(c,'Inv_YSize')),
        '%sx%s'%(f(s,'Inv_XSize'),f(s,'Inv_YSize')),
        '%sx%s'%(f(hh,'Inv_XSize'),f(hh,'Inv_YSize')),
        f(c,'Category')[:40]))
print()
print('客户端这两件:')
for i in ('93848','60010031'):
    print(' ',i, {k:cli[i].get(k) for k in ('Inv_XSize','Inv_YSize','Bundle_Max','File_InvImage','Category')})