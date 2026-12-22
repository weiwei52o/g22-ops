import os, shutil, hashlib, subprocess, datetime
MASTER=r'D:\MabinogiPotato\package\470_SQ.pack'
UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
MAN=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
VER=r'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
OLD=MASTER+'.orig_20261203_225031'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
print('备份包', os.path.getsize(OLD), sha(OLD))
shutil.copy2(OLD, MASTER); shutil.copy2(OLD, UPD)
size=os.path.getsize(MASTER); h=sha(MASTER)
raw=open(MAN,'rb').read().decode('utf-8-sig'); lines=raw.split('\r\n')
lines=[('package/470_SQ.pack|%d|%s'%(size,h)) if l.startswith('package/470_SQ.pack|') else l for l in lines]
open(MAN,'wb').write('\r\n'.join(lines).encode('utf-8'))
open(VER,'wb').write(b'1.2.98')
print('已回滚', size, h)
r=subprocess.run(['pwsh','-NoProfile','-File',r'D:\g22\_tools\launcher_signing\签名更新清单.ps1','-Manifest',MAN,'-Version','1.2.98','-Write'],capture_output=True,text=True)
print(r.stdout[-260:])


