import re
p=r'D:\g22\_extract_g22srv_full\server\GameServer64_ch1\data\features.xml.compiled'
d=open(p,'rb').read()
s=d[2:].decode('utf-16-le','ignore')
strs=[m.group(0) for m in re.finditer(r'[ -~]{3,}', s)]
print(len(strs))
for t in strs[:40]: print(repr(t))
