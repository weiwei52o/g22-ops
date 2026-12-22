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
ids=['92392','92393','92394','92395','92396','93848','50100950','60010031']
for i in ids:
    c,s=cli[i],sv[i]
    print('===',i)
    for k in dict.fromkeys(list(c)+list(s)):
        if c.get(k)!=s.get(k):
            print('   %-18s 客户端=%-60s 服务端=%s'%(k,str(c.get(k))[:60],str(s.get(k))[:60]))