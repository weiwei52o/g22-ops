import os, hashlib, shutil, datetime
MAN=r'D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt'
TS=datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
BAK=MAN.replace('.txt','.bak_pet_%s'%TS)
LOCAL=r'D:\MabinogiPotato'
WEB=r'D:\g22\_newshop\server\wwwroot\web\updates'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
def entry(rel):
    p=os.path.join(LOCAL, rel.replace('/', os.sep))
    return '%s|%d|%s'%(rel, os.path.getsize(p), sha(p))
raw=open(MAN,'rb').read().decode('utf-8-sig')
lines=raw.split('\r\n')
print('首行', lines[0][:40], '总行', len(lines))
new=[]
for l in lines:
    if l.startswith('data/db/pet/PetRaceDesc.xml|'):
        new.append(entry('data/db/pet/PetRaceDesc.xml'))
    else:
        new.append(l)
icons=[entry('data/gfx/image/gui_miniportrait_card_partner_female.dds'),
       entry('data/gfx/image/gui_miniportrait_card_partner_male.dds')]
existing={l.split('|')[0] for l in new}
icons=[i for i in icons if i.split('|')[0] not in existing]
if icons:
    idx=max(i for i,l in enumerate(new) if l.startswith('data/gfx/image/'))
    new[idx+1:idx+1]=icons
shutil.copy2(MAN, BAK)
open(MAN,'wb').write('\r\n'.join(new).encode('utf-8'))
print('备份', BAK)
print('新增', icons)
for l in new:
    if l.startswith('data/db/pet/PetRaceDesc.xml|') or 'partner_female' in l or 'partner_male' in l: print(' ', l)
for rel in ('data/db/pet/PetRaceDesc.xml','data/gfx/image/gui_miniportrait_card_partner_female.dds','data/gfx/image/gui_miniportrait_card_partner_male.dds'):
    src=os.path.join(LOCAL, rel.replace('/',os.sep)); dst=os.path.join(WEB, rel.replace('/',os.sep))
    os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copy2(src,dst)
    print('已同步', dst, os.path.getsize(dst))
