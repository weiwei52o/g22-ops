import sys, os, shutil, hashlib, subprocess, datetime
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
MASTER=r'D:\MabinogiPotato\package\470_SQ.pack'
UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
LOOSE=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
LOOSE_UPD=r'D:\g22\_newshop\server\wwwroot\web\updates\data\db\pet\PetRaceDesc.xml'
MAN=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
VER=r'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt'
SRC=r'D:\g22\_tools\_pet663.xml'
ICON=r'D:\MabinogiPotato\data\gfx\image\gui_miniportrait_card_pet_unknown.dds'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
ts=datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
shutil.copy2(MASTER, MASTER+'.orig_'+ts)
shutil.copy2(LOOSE, LOOSE+'.bak_'+ts)
shutil.copy2(SRC, LOOSE); shutil.copy2(SRC, LOOSE_UPD)
content=open(LOOSE,'rb').read()
pk=pp.read_pack(MASTER)
tmp=MASTER+'.new'
print('重建', pp.build(pk, r'db\pet\petracedesc.xml', content, tmp), os.path.getsize(tmp))
r=subprocess.run(['py', r'D:\g22\_tools\_validate_pack_any.py', tmp], capture_output=True, text=True)
print('校验', (r.stdout or '').strip()[-120:])
if '异常 0' not in (r.stdout or ''):
    print('校验未通过'); sys.exit(1)
os.replace(tmp, MASTER); shutil.copy2(MASTER, UPD)
psize=os.path.getsize(MASTER); psha=sha(MASTER)
raw=open(MAN,'rb').read().decode('utf-8-sig'); lines=raw.split('\r\n')
newp='package/470_SQ.pack|%d|%s'%(psize,psha)
newpet='data/db/pet/PetRaceDesc.xml|%d|%s'%(os.path.getsize(LOOSE), sha(LOOSE))
newicon='data/gfx/image/gui_miniportrait_card_pet_unknown.dds|%d|%s'%(os.path.getsize(ICON), sha(ICON))
out=[]; hasicon=False
for l in lines:
    if l.startswith('package/470_SQ.pack|'): out.append(newp)
    elif l.startswith('data/db/pet/PetRaceDesc.xml|'): out.append(newpet)
    elif l.startswith('data/gfx/image/gui_miniportrait_card_pet_unknown.dds|'): out.append(newicon); hasicon=True
    else: out.append(l)
if not hasicon: out.append(newicon)
open(MAN,'wb').write('\r\n'.join(out).encode('utf-8'))
open(VER,'wb').write(b'1.3.2')
r2=subprocess.run(['pwsh','-NoProfile','-File',r'D:\g22\_tools\launcher_signing\签名更新清单.ps1','-Manifest',MAN,'-Version','1.3.2','-Write'],capture_output=True,text=True)
print('包', psize, psha); print((r2.stdout or '')[-160:])
