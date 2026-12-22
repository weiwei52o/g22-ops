import hashlib, urllib.request
B=r'D:\g22\_tools\补丁看板.txt'
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pet=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
icon=r'D:\MabinogiPotato\data\gfx\image\gui_miniportrait_card_pet_unknown.dds'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
lines=open(B,'rb').read().decode('utf-8').splitlines()
out=[]; hasicon=False
for l in lines:
    if l.startswith('package/470_SQ.pack|'):
        out.append('package/470_SQ.pack|%s|1.3.2：宠物表仍保留 663 条（不删条目，避免客户端登录阶段闪退），109 条补图（102 条空壳用灰色问号占位并挪到列表末尾），18 条错图标修正'%sha(pack))
    elif l.startswith('data/db/pet/PetRaceDesc.xml|'):
        out.append('data/db/pet/PetRaceDesc.xml|%s|散文件同步 663 条带图版本（1.3.2）'%sha(pet))
    elif l.startswith('data/gfx/image/gui_miniportrait_card_pet_unknown.dds|'):
        out.append('data/gfx/image/gui_miniportrait_card_pet_unknown.dds|%s|空壳宠占位图标（灰底问号，32x32 DXT1）'%sha(icon)); hasicon=True
    else:
        out.append(l)
if not hasicon:
    out.append('data/gfx/image/gui_miniportrait_card_pet_unknown.dds|%s|空壳宠占位图标（灰底问号，32x32 DXT1）'%sha(icon))
open(B,'wb').write('\n'.join(out).encode('utf-8'))
r=urllib.request.Request('http://127.0.0.1:18085/Launcher/version.txt',headers={'Host':'rd.343499.xyz'})
print('线上版本', urllib.request.urlopen(r,timeout=15).read().decode().strip())
