import os, shutil, hashlib, re, time
ts = '20261204_01'
def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for c in iter(lambda: f.read(1 << 20), b''): h.update(c)
    return h.hexdigest()

NEWPACK = r'D:\g22\_tools\_470_SQ_136.pack'
NEWNAME = r'D:\g22\_tools\_race_china_sorted_u16.txt'
P1 = r'D:\MabinogiPotato\package\470_SQ.pack'
P2 = r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
N1 = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
N2 = r'D:\g22\_newshop\server\wwwroot\web\updates\data\local\xml\Race.china.txt'
MAN = r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'

for p in (P1, P2, N1, N2, MAN):
    shutil.copy2(p, p + '.bak_sorted136_' + ts)
psha = sha(NEWPACK); psz = os.path.getsize(NEWPACK)
nsha = sha(NEWNAME); nsz = os.path.getsize(NEWNAME)
print('new pack', psz, psha); print('new names', nsz, nsha)
shutil.copy2(P1, P1 + '.tmp136'); os.replace(NEWPACK, P1)
shutil.copy2(P1, P2)
shutil.copy2(N1, N1 + '.tmp136'); os.replace(NEWNAME, N1)
shutil.copy2(N1, N2)
print('pack 母本', os.path.getsize(P1), sha(P1) == psha, '镜像', os.path.getsize(P2), sha(P2) == psha)
print('names 母本', os.path.getsize(N1), sha(N1) == nsha, '镜像', os.path.getsize(N2), sha(N2) == nsha)

raw = open(MAN, 'rb').read().decode('utf-8')
lines = raw.split('\r\n')
done = 0
for i, ln in enumerate(lines):
    if ln.startswith('package/470_SQ.pack|'):
        print('旧行', ln); lines[i] = 'package/470_SQ.pack|%d|%s' % (psz, psha); done += 1
    elif ln.replace('\\', '/').lower().startswith('data/local/xml/race.china.txt|'):
        print('旧行', ln); lines[i] = 'data/local/xml/Race.china.txt|%d|%s' % (nsz, nsha); done += 1
print('改行数', done)
open(MAN, 'wb').write('\r\n'.join(lines).encode('utf-8'))
print('files.txt', os.path.getsize(MAN), sha(MAN))
