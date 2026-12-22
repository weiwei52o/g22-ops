p=r'D:\g22\server_yd\server\GameServer64_ch1\ServerInfo.ini'
raw=open(p,'rb').read()
import re
m=re.search(rb'(?m)^SERVER_NAME\s*=\s*(.*)$', raw)
print('before:', m.group(0))
new=raw[:m.start(1)]+bytes.fromhex('c6b5b5c031')+raw[m.end(1):]   # GBK 频道1
open(p,'wb').write(new)
m2=re.search(rb'(?m)^SERVER_NAME\s*=\s*(.*)$', open(p,'rb').read())
print('after :', m2.group(0), 'decoded:', m2.group(1).decode('gbk'))
