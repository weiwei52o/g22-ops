p=r'D:\g22\server_yd\server\GameServer64_ch1\ServerInfo.ini'
raw=open(p,'rb').read()
n=raw.count(b'192.168.200.5')
open(p,'wb').write(raw.replace(b'192.168.200.5', b'127.0.0.1'))
print('替换协调地址 %d 处' % n)
raw2=open(p,'rb').read()
import re
for k in (b'COORDINATOR_ADDRESS', b'SERVER_NAME', b'SERVER_PORT '):
    m=re.search(rb'(?m)^'+k.strip()+rb'\s*=\s*(.*)$', raw2)
    if m: print(m.group(0))
