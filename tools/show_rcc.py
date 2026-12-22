import re
p=r'D:\g22\server_yd\server\RCSWork(Client)\RCCconfig.xml'
txt=open(p,'rb').read().decode('utf-16')
for m in re.finditer(r'192\.168\.200\.5', txt):
    print(repr(txt[max(0,m.start()-60):m.end()+40]))
