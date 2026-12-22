import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack)
for e in pk['entries']:
    n=pp.entry_name(e).lower()
    if 'url' in n or 'serverlist' in n:
        print(n, e['usize'])