import re
p=r'D:\g22\server_yd\server\LoginServer64\LoginServer2.exe'
d=open(p,'rb').read()
print('size', len(d))
for pat in [b'gfSAOCollaboration', b'gfMotionableWing', b'unknown feature type', b'rebuild features.xml']:
    print(pat, d.find(pat))
# 提取 ascii 字符串里以 gf 开头或 feature 开头的
strs=re.findall(rb'[\x20-\x7e]{4,64}', d)
gf=[s.decode() for s in strs if s.startswith(b'gf')]
print('gf strings', len(gf), gf[:15])
fe=[s.decode() for s in strs if s.lower().startswith(b'feature')]
print('feature strings', len(fe), fe[:15])
