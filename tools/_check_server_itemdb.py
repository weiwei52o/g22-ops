import re
p=r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
t=open(p,'rb').read().decode('utf-8-sig')
ids=['92393','92394','92395','92396','93848','93849','60010031','50100950','50002010','50100040','50100039','2070','50100951']
keys=['ID','Category','DB_StoreType','Text_Name0','Text_Name1','Text_Desc1','Bundle_Max','Price_Buy','File_InvImage','Attr_Type','Attr_ActionFlag']
for i in ids:
    m=re.search(r'<Mabi_Item\s+ID="%s"[^>]*>'%i,t)
    if not m:
        print(i,'NOT FOUND'); continue
    a=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(0)))
    print('---',i)
    for k in keys:
        if k in a: print('   ',k,'=',a[k])
    # extras hinting destroy timer
    if 'destroytime' in a.get('Category',''):
        print('    !! 有销毁计时 Category')