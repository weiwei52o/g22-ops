import sys
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
for pack,tag in ((r'D:\MabinogiPotato\package\470_SQ.pack.orig_20261203_224253','原版'),
                 (r'D:\MabinogiPotato\package\470_SQ.pack','现在1.3.1')):
    pk=pp.read_pack(pack)
    print('==',tag, pack, 'fmt',pk['fmt'],'entries',len(pk['entries']))
    for e in pk['entries']:
        n=pp.entry_name(e).lower()
        if n in ('db\\pet\\petracedesc.xml','db\\layout2\\newcharacter\\selectcolor.xml'):
            d={k:v for k,v in e.items() if k!='name'}
            print('  ',n, d)

