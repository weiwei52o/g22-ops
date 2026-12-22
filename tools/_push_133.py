# -*- coding: utf-8 -*-
"""1.3.3：把 data 覆盖目录的 PetRaceDesc 换回 561 版（删 33000-33101 空壳），四表重新一致。不动包。"""
import os, shutil, hashlib, time

D   = r'D:\MabinogiPotato\data\db\pet'
W   = r'D:\g22\_newshop\server\wwwroot\web'
UPD = os.path.join(W, r'updates\data\db\pet')
L   = os.path.join(W, 'Launcher')
ts  = time.strftime('%Y%m%d_%H%M%S')

src = os.path.join(D, 'PetRaceDesc.xml.bak_20261203_231744')
assert os.path.getsize(src) == 930928

# 1. 备份当前（663 版）
cur = os.path.join(D, 'PetRaceDesc.xml')
shutil.copy2(cur, os.path.join(D, 'PetRaceDesc.xml.bak_663_%s' % ts))
shutil.copy2(os.path.join(L, 'files.txt'), os.path.join(L, 'files.txt.bak_pet133_%s' % ts))
shutil.copy2(os.path.join(L, 'files.txt.sig'), os.path.join(L, 'files.txt.sig.bak_pet133_%s' % ts))
shutil.copy2(os.path.join(L, 'version.txt'), os.path.join(L, 'version.txt.bak_pet133_%s' % ts))

# 2. 覆盖到客户端 data + 线上 updates 镜像
shutil.copy2(src, cur)
os.makedirs(UPD, exist_ok=True)
shutil.copy2(src, os.path.join(UPD, 'PetRaceDesc.xml'))
raw = open(cur, 'rb').read()
sha = hashlib.sha256(raw).hexdigest()
size = len(raw)
print('新版 desc', size, sha)

# 3. 改清单那一行
p = os.path.join(L, 'files.txt')
text = open(p, 'rb').read().decode('utf-8-sig')
lines = text.split('\r\n')
new = []
hit = 0
for ln in lines:
    if ln.startswith('data/db/pet/PetRaceDesc.xml|'):
        new.append('data/db/pet/PetRaceDesc.xml|%d|%s' % (size, sha)); hit += 1
    else:
        new.append(ln)
assert hit == 1, hit
open(p, 'wb').write('\r\n'.join(new).encode('utf-8'))
print('清单已改，行数', len(new))

# 4. 版本 1.3.3
open(os.path.join(L, 'version.txt'), 'wb').write(b'1.3.3')
print('版本写入 1.3.3')
