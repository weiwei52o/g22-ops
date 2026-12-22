import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
names = [pp.entry_name(e) for e in pk['entries']]
hits = [n for n in names if 'appearancechange' in n.lower()]
print('包内相关条目:')
for n in hits: print('  ', n, names.count(n))
dups = {}
for n in names: dups[n.lower()] = dups.get(n.lower(),0)+1
print('重名条目:', [k for k,v in dups.items() if v>1][:10])
# 打印我们那条的内容指纹
for e in pk['entries']:
    if pp.entry_name(e).lower() == r'db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml'.lower():
        raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
        print('条目', pp.entry_name(e), len(raw))
