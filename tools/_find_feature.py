import sys, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import read_pack, entry_name
pk = read_pack(r'D:\MabinogiPotato\package\470_SQ.pack')
for e in pk['entries']:
    n = entry_name(e)
    if 'feature' in n.lower():
        print('PACK:', n, e['usize'])
print('--- 本地 data 目录 ---')
for root,dirs,files in os.walk(r'D:\MabinogiPotato\data'):
    for f in files:
        if 'feature' in f.lower():
            p=os.path.join(root,f); print('DATA:', p, os.path.getsize(p))
print('--- 客户端根目录 feature* ---')
for f in os.listdir(r'D:\MabinogiPotato'):
    if 'feature' in f.lower(): print('ROOT:', f, os.path.getsize(os.path.join(r'D:\MabinogiPotato',f)))
