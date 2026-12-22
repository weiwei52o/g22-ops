import os
root = r'D:\MabinogiPotato'
probe = ['SelectColorBox','AppearanceChangeFrame','PreviewButton','RecommendGoodsFrame','OddEyeColorButton','ShowEquipmentBuutton','RebirthCharacterRenewal']
for fn in ('Client.exe','Mabinogi.dll','G22Launcher.exe'):
    p=os.path.join(root,fn)
    if not os.path.exists(p): continue
    d=open(p,'rb').read()
    print('==',fn,len(d))
    for k in probe:
        a=d.count(k.encode()); b=d.count(k.encode('utf-16-le'))
        print('   %-26s ascii=%-3d utf16=%-3d' % (k,a,b))
