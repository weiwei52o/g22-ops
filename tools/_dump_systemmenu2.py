import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm={pp.entry_name(e).lower():e for e in pk['entries']}
e=nm[r'db\layout2\systemmenu.xml']
raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
print(raw.decode('utf-16'))