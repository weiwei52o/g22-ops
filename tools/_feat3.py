p=r'D:\MabinogiPotato\features.xml.compiled'
b=open(p,'rb').read()
d=bytes(x & 0x7F for x in b)
t=d.decode('utf-16-be','replace')
print('len',len(t))
print('Tutorial idx', t.find('Tutorial'))
i=0
while True:
    i=t.find('Tutorial', i)
    if i<0: break
    print(repr(t[max(0,i-60):i+80]))
    i+=1
