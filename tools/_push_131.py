import sys, os, shutil, hashlib, subprocess, datetime, time
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

MASTER=r'D:\MabinogiPotato\package\470_SQ.pack'
UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
LOOSE=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
LOOSE_UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\data\db\pet\PetRaceDesc.xml'
MAN=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
VER=r'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
SRC=r'D:\g22\_tools\_pet561.xml'
NEWVER='1.3.1'
ts=datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()

shutil.copy2(MASTER, MASTER+'.orig_'+ts)
shutil.copy2(LOOSE, LOOSE+'.bak_'+ts)
shutil.copy2(SRC, LOOSE)
shutil.copy2(SRC, LOOSE_UPD)
print('散文件已换成 561 条', os.path.getsize(LOOSE), sha(LOOSE))

content=open(LOOSE,'rb').read()
pk=pp.read_pack(MASTER)
tmp=MASTER+'.new'
info=pp.build(pk, r'db\pet\petracedesc.xml', content, tmp)
print('重建', info, os.path.getsize(tmp))
r=subprocess.run(['py', r'D:\g22\_tools\_validate_pack_any.py', tmp], capture_output=True, text=True)
print('校验输出尾:', (r.stdout or '').strip()[-200:], (r.stderr or '').strip()[-200:])
if 'OK' not in (r.stdout or ''):
    print('校验未通过，终止'); sys.exit(1)
os.replace(tmp, MASTER)
shutil.copy2(MASTER, UPD)
psize=os.path.getsize(MASTER); psha=sha(MASTER)
print('新包', psize, psha)

raw=open(MAN,'rb').read().decode('utf-8-sig'); lines=raw.split('\r\n')
newp='package/470_SQ.pack|%d|%s'%(psize,psha)
newpet='data/db/pet/PetRaceDesc.xml|%d|%s'%(os.path.getsize(LOOSE), sha(LOOSE))
out=[]
for l in lines:
    if l.startswith('package/470_SQ.pack|'): out.append(newp)
    elif l.startswith('data/db/pet/PetRaceDesc.xml|'): out.append(newpet)
    else: out.append(l)
open(MAN,'wb').write('\r\n'.join(out).encode('utf-8'))
open(VER,'wb').write(NEWVER.encode())
print('清单/版本已写', newpet)
r2=subprocess.run(['pwsh','-NoProfile','-File',r'D:\g22\_tools\launcher_signing\签名更新清单.ps1','-Manifest',MAN,'-Version',NEWVER,'-Write'],capture_output=True,text=True)
print((r2.stdout or '')[-200:])
