import re,sys
p=r'D:\g22\server_yd\server\GameServer64_ch1\ServerInfo.ini'
b=open(p,'rb').read()
s=b.decode('latin-1')
n=re.sub(r'SERVER_NAME\s*=\s*[^\r\n]*','SERVER_NAME = TEST_WORLD', s, count=1)
open(p,'wb').write(n.encode('latin-1'))
print('ok, first3', open(p,'rb').read(3))
print([l for l in n.splitlines() if 'SERVER_NAME' in l])
