import sys, os, shutil
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

master = r'D:\MabinogiPotato\package\470_SQ.pack'
tmp = master + '.new'
content = open(r'D:\g22\_tools\_appearancechangeframe_new.xml','rb').read()
pk = pp.read_pack(master)
info = pp.build(pk, r'db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml', content, tmp)
print('重建完成', info, ' 文件大小', os.path.getsize(tmp))
