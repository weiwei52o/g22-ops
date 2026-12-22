import os, hashlib
ts = '20261204_0140'
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for c in iter(lambda: f.read(1 << 20), b''): h.update(c)
    return h.hexdigest()

NEWPACK = r'D:\g22\_tools\_470_SQ_136.pack'
NEWNAME = r'D:\g22\_tools\_race_china_sorted_u16.txt'
P1 = r'D:\MabinogiPotato\package\470_SQ.pack'
P2 = r'D:\g22\_newshop\server\_master\updates\package\470_SQ.pack'
N1 = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
N2 = r'D:\g22\_newshop\server\_master\updates\data\local\xml\Race.china.txt'
MAN = r'D:\g22\_newshop\server\_master\Launcher\files.txt'

psha = sha(NEWPACK); psz = os.path.getsize(NEWPACK)
nsha = sha(NEWNAME); nsz = os.path.getsize(NEWNAME)
print('new pack', psz, psha, '| new names', nsz, nsha)

os.replace(P1, P1 + '.bak_v135_' + ts)          # 1.3.5 包留档（改名，不占空间）
os.replace(NEWPACK, P1)
os.replace(N2, N2 + '.bak_v135_' + ts)          # 镜像旧名字表留档
os.replace(N1, N1 + '.bak_v135_' + ts)
os.replace(P2, P2 + '.bak_v135_' + ts)
os.link(P1, P2)                                  # 镜像包与母本硬链接，零额外空间

import shutil
shutil.copy2(NEWNAME, N1)
shutil.copy2(NEWNAME, N2)

print('pack 一致', sha(P1) == psha, os.path.getsize(P2) == psz, sha(P2) == psha)
print('names 一致', sha(N1) == nsha, sha(N2) == nsha)

raw = open(MAN, 'rb').read().decode('utf-8')
lines = raw.split('\r\n')
done = 0
for i, ln in enumerate(lines):
    if ln.startswith('package/470_SQ.pack|'):
        print('旧', ln); lines[i] = 'package/470_SQ.pack|%d|%s' % (psz, psha); done += 1
    elif ln.replace('\\', '/').lower().startswith('data/local/xml/race.china.txt|'):
        print('旧', ln); lines[i] = 'data/local/xml/Race.china.txt|%d|%s' % (nsz, nsha); done += 1
print('改行数', done)
open(MAN, 'wb').write('\r\n'.join(lines).encode('utf-8'))
print('files.txt', os.path.getsize(MAN), sha(MAN))
