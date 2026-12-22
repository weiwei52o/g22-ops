import os, shutil, hashlib, datetime, re, subprocess
TS=datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
MASTER=r'D:\MabinogiPotato\package\470_SQ.pack'
NEW=MASTER+'.new'
UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
MAN=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
VER=r'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
# 1) 备份
shutil.copy2(MASTER, MASTER+'.orig_'+TS)
shutil.copy2(MAN, MAN.replace('.txt','.bak_pack199_%s'%TS))
# 2) 覆盖母本 + 线上
shutil.move(NEW, MASTER); shutil.copy2(MASTER, UPD)
size=os.path.getsize(MASTER); h=sha(MASTER)
print('pack', size, h)
# 3) 改清单 pack 行
raw=open(MAN,'rb').read().decode('utf-8-sig')
lines=raw.split('\r\n')
lines=[ ('package/470_SQ.pack|%d|%s'%(size,h)) if l.startswith('package/470_SQ.pack|') else l for l in lines]
open(MAN,'wb').write('\r\n'.join(lines).encode('utf-8'))
print('清单已更新', [l for l in lines if l.startswith('package/470_SQ.pack|')])
# 4) 版本 + 签名
open(VER,'wb').write(b'1.3.0')
r=subprocess.run(['pwsh','-NoProfile','-File',r'D:\g22\_tools\launcher_signing\签名更新清单.ps1','-Manifest',MAN,'-Version','1.3.0','-Write'],capture_output=True,text=True)
print(r.stdout[-500:])
