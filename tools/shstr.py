import re, os
p=r'D:\g22\server_yd\server\GameServer64_ch1\ServiceHack.dll'
print('size', os.path.getsize(p))
d=open(p,'rb').read()
s=[x.decode('latin1') for x in re.findall(rb'[\x20-\x7e]{5,90}', d)]
print('--- ascii ---'); [print('  ',x) for x in s[:60]]
w=[x.decode('utf-16-le') for x in re.findall(rb'(?:[\x20-\x7e]\x00){5,90}', d)]
print('--- wide ---'); [print('  ',x) for x in w[:60]]
