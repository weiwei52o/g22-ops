import hashlib, os
B=r'D:\g22\_tools\补丁看板.txt'
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest()
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pet=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
lines=open(B,'rb').read().decode('utf-8').splitlines()
out=[]
for l in lines:
    if l.startswith('package/470_SQ.pack|'):
        out.append('package/470_SQ.pack|%s|包内宠物新建表 561 条（只删 33000-33101 共 102 条空壳，补 18 处图标，31 条道具/伙伴保留避免悬空引用）；色板 4 列 26px、试穿 y=232，1.3.1'%sha(pack))
    elif l.startswith('data/db/pet/PetRaceDesc.xml|'):
        out.append('data/db/pet/PetRaceDesc.xml|%s|宠物新建列表：删 33000-33101 空壳 102 条、补全 18 条缺失图标（1.3.1）'%sha(pet))
    else:
        out.append(l)
open(B,'wb').write('\n'.join(out).encode('utf-8'))
print('看板已更新')
