# -*- coding: utf-8 -*-
"""发布 1.3.4：新包替换母本 + 线上，改清单 pack 行，版本 1.3.4。"""
import os, shutil, hashlib, time
MASTER = r'D:\MabinogiPotato\package\470_SQ.pack'
NEW    = MASTER + '.step4'
ONLINE = r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
L      = r'D:\g22\_newshop\server\wwwroot\web\Launcher'
ts = time.strftime('%Y%m%d_%H%M%S')

raw = open(NEW, 'rb').read()
size, sha = len(raw), hashlib.sha256(raw).hexdigest()
print('新包', size, sha)

for p in (os.path.join(L, 'files.txt'), os.path.join(L, 'files.txt.sig'), os.path.join(L, 'version.txt')):
    shutil.copy2(p, p + '.bak_pet134_' + ts)

os.replace(NEW, MASTER)
shutil.copy2(MASTER, ONLINE)
print('母本/线上已替换；母本', os.path.getsize(MASTER), '线上', os.path.getsize(ONLINE))

p = os.path.join(L, 'files.txt')
lines = open(p, 'rb').read().decode('utf-8-sig').split('\r\n')
out, hit = [], 0
for ln in lines:
    if ln.startswith('package/470_SQ.pack|'):
        out.append('package/470_SQ.pack|%d|%s' % (size, sha)); hit += 1
    else:
        out.append(ln)
assert hit == 1, hit
open(p, 'wb').write('\r\n'.join(out).encode('utf-8'))
open(os.path.join(L, 'version.txt'), 'wb').write(b'1.3.4')
print('清单 pack 行已改，版本 1.3.4')
