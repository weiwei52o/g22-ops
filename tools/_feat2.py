p=r'D:\MabinogiPotato\features.xml.compiled'
b=open(p,'rb').read()
d=bytes(x & 0x7F for x in b)
for enc in ('utf-16-le','utf-8'):
    try: t=d.decode(enc,'replace')
    except: continue
    print('==',enc,'Tutorial=',t.find('Tutorial'),'gfTut=',t.find('gfTutorialRenewal2014'),'len=',len(t))
open(r'D:\g22\_tools\_features_dec.txt','wb').write(d)
t=d.decode('utf-16-le','replace')
print(t[:1500].replace('\x00',''))
