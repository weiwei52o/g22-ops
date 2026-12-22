import re
a={}; b={}
for p,d in ((r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml',a),
            (r'D:\g22\_newshop\server\GameServer64_house\data\db\itemdb.xml',b)):
    t=open(p,'rb').read().decode('utf-8-sig')
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>',t):
        at=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(1)))
        if at.get('ID') in ('93848','60010031'):
            d[at['ID']]=at
for i in ('93848','60010031'):
    print('=== ',i)
    ka,kb=a[i],b[i]
    for k in dict.fromkeys(list(ka)+list(kb)):
        if ka.get(k)!=kb.get(k):
            print('  ',k,'\n     ch1  :',ka.get(k),'\n     house:',kb.get(k))