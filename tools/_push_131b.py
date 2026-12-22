import os, shutil, hashlib, subprocess
MASTER=r'D:\MabinogiPotato\package\470_SQ.pack'
UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
LOOSE=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
MAN=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
VER=r'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
tmp=MASTER+'.new'
os.replace(tmp, MASTER); shutil.copy2(MASTER, UPD)
psize=os.path.getsize(MASTER); psha=sha(MASTER)
print('新包', psize, psha, '线上一致', sha(UPD)==psha)
raw=open(MAN,'rb').read().decode('utf-8-sig'); lines=raw.split('\r\n')
newp='package/470_SQ.pack|%d|%s'%(psize,psha)
newpet='data/db/pet/PetRaceDesc.xml|%d|%s'%(os.path.getsize(LOOSE), sha(LOOSE))
out=[]
for l in lines:
    if l.startswith('package/470_SQ.pack|'): out.append(newp)
    elif l.startswith('data/db/pet/PetRaceDesc.xml|'): out.append(newpet)
    else: out.append(l)
open(MAN,'wb').write('\r\n'.join(out).encode('utf-8'))
open(VER,'wb').write(b'1.3.1')
r=subprocess.run(['pwsh','-NoProfile','-File',r'D:\g22\_tools\launcher_signing\签名更新清单.ps1','-Manifest',MAN,'-Version','1.3.1','-Write'],capture_output=True,text=True)
print((r.stdout or '')[-200:])
