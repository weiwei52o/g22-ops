import os, shutil, hashlib, time, re
ts = time.strftime('%Y%m%d_%H%M%S')
PK = r'D:\MabinogiPotato\package\470_SQ.pack'
PKM = r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
NEW = r'D:\g22\_tools\_470_SQ_135.pack'
DAT = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
DATM = r'D:\g22\_newshop\server\wwwroot\web\updates\data\local\xml\Race.china.txt'
NEWTXT = r'D:\g22\_tools\_race_china_new_u16.txt'
MAN = r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'

def sha(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest(), os.path.getsize(p)

# 备份
bk_pack = PK + '.bak_names135_' + ts
bk_dat = DAT + '.bak_names135_' + ts
shutil.copy2(PK, bk_pack)
shutil.copy2(DAT, bk_dat)
print('备份', bk_pack, os.path.getsize(bk_pack))
print('备份', bk_dat, os.path.getsize(bk_dat))

# 换包
shutil.copy2(NEW, PK)
shutil.copy2(NEW, PKM)
psha, psize = sha(PK)
msha, msize = sha(PKM)
print('母本包', psize, psha, '| 镜像', msize, msha, '| 一致', psha == msha)
tsha, tsize = sha(PK)  # placeholder

# 换名字表
shutil.copy2(NEWTXT, DAT)
shutil.copy2(NEWTXT, DATM)
dsha, dsize = sha(DAT)
dmsha, dmsize = sha(DATM)
print('data 名字表', dsize, dsha, '| 镜像', dmsize, dmsha, '| 一致', dsha == dmsha)

# 改清单
txt = open(MAN, 'r', encoding='utf-8', newline='').read()
lines = txt.split('\r\n')
changed = 0
for i, ln in enumerate(lines):
    if ln.startswith('package/470_SQ.pack|'):
        lines[i] = 'package/470_SQ.pack|%d|%s' % (psize, psha); changed += 1
    elif ln.startswith('data/local/xml/Race.china.txt|'):
        lines[i] = 'data/local/xml/Race.china.txt|%d|%s' % (dsize, dsha); changed += 1
assert changed == 2, changed
open(MAN + '.bak_names135_' + ts, 'w', encoding='utf-8', newline='').write(txt)
open(MAN, 'w', encoding='utf-8', newline='').write('\r\n'.join(lines))
print('清单已更新 2 行，', os.path.getsize(MAN), 'B')
