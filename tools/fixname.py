import io, re, sys
src=r'D:\g22\_newshop\server\GameServer64_ch1\ServerInfo.ini'
dst=r'D:\g22\server_yd\server\GameServer64_ch1\ServerInfo.ini'
raw=open(src,'rb').read()
m=re.search(rb'(?m)^SERVER_NAME\s*=\s*(.*)$', raw)
print('原始 SERVER_NAME 行字节:', m.group(0) if m else '未找到')
try:
    print('按 GBK 解:', m.group(1).decode('gbk', errors='replace') if m else '')
except Exception as e:
    print(e)
new=raw
if m:
    new=raw[:m.start(1)]+b'CH1'+raw[m.end(1):]
open(dst,'wb').write(new)
print('已写入，SERVER_NAME=CH1, 大小', len(new))
raw2=open(dst,'rb').read()
m2=re.search(rb'(?m)^SERVER_NAME\s*=\s*(.*)$', raw2)
print('写后确认:', m2.group(0))
