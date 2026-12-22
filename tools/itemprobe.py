import re
p=r'D:\g22\server_yd\server\LoginServer64\data\db\itemdb.xml'
d=open(p,'rb').read()
for n in (b'2',b'330',b'1199'):
    for pat in (rb'ID="'+n+rb'"', rb'id="'+n+rb'"'):
        i=d.find(pat)
        if i>=0:
            print('===',n,pat,'at',i)
            print(d[max(0,i-200):i+500].decode('utf-8','replace'))
            break
    else:
        print('===',n,'not found as ID')
