import re
p=r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
d=open(p,'rb').read()
def strs(b):
    return [x.decode('latin1') for x in re.findall(rb'[\x20-\x7e]{6,80}', b)]
s=strs(d)
kw=[k for k in s if any(t in k.lower() for t in ['sublocale','servergroup','chatip','logip','code:','press any','waiting','ready','start server','op tool','rcs'])]
for k in kw[:40]: print(' ', k[:90])
print('--- 宽字符 ---')
w=[x.decode('utf-16-le') for x in re.findall(rb'(?:[\x20-\x7e]\x00){6,80}', d)]
kw2=[k for k in w if any(t in k.lower() for t in ['sublocale','servergroup','code:','waiting','press any','ready','rcs','op tool'])]
for k in kw2[:40]: print(' ', k[:90])
