import sys, zlib, os, re, xml.etree.ElementTree as ET
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
def get(name):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==name.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
raw=get(r'local\xml\race.china.txt')
print('bytes', len(raw))
try:
    txt=raw.decode('utf-8')
except:
    txt=raw.decode('utf-16', 'ignore')
print(txt[:300])
open(r'D:\g22\_tools\_race_china.txt','w',encoding='utf-8').write(txt)
# find 男妖
for m in re.finditer('男妖', txt):
    print(txt[max(0,m.start()-200):m.start()+80].replace('\n','|'))
