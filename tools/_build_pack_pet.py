import sys, os, shutil
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
master=r'D:\MabinogiPotato\package\470_SQ.pack'
tmp=master+'.new'
content=open(r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml','rb').read()
print('待写入长度', len(content))
pk=pp.read_pack(master)
info=pp.build(pk, r'db\pet\petracedesc.xml', content, tmp)
print('重建完成', info, '大小', os.path.getsize(tmp))
