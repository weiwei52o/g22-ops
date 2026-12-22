import os, sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
base = r'D:\MabinogiPotato\data'
mp = os.path.join(base, 'gfx', 'image')
files = os.listdir(mp) if os.path.isdir(mp) else []
print('data\\gfx\\image 文件数', len(files))
mini = [f for f in files if f.lower().startswith('gui_miniportrait_card_pet')]
print('miniportrait_card_pet*', len(mini))
print('\n'.join(sorted(mini)[:15]))
qdir = os.path.join(base, 'material', 'etc', 'pet_card')
print('pet_card 目录存在', os.path.isdir(qdir), len(os.listdir(qdir)) if os.path.isdir(qdir) else 0)
