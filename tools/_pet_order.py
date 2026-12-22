import sys, zlib, re, xml.etree.ElementTree as ET
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
names={}
for l in open(r'D:\g22\_tools\_race_china.txt',encoding='utf-8'):
    m=re.match(r'^(\d+)\t(.+)$', l.strip())
    if m: names[int(m.group(1))]=m.group(2).strip()
p=r'D:\MabinogiPotato\package\470_SQ.pack'; pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
for e in pk['entries']:
    if pp.entry_name(e).lower()==r'db\race.xml':
        txt=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])).decode('utf-16','ignore')
li={m.group(1):int(m.group(2)) for m in re.finditer(r'<Race ID="(\d+)"[^>]*?LocalName="_LT\[xml\.race\.(\d+)\]"', txt)}
pets=ET.parse(r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml').getroot().findall('Pet')
def pi(q):
    v=q.get('position_index')
    return int(v) if v and v.isdigit() else 99999
srt=sorted(pets, key=pi)
print('position_index 有值的', sum(1 for q in pets if q.get('position_index')))
print('--- 按 position_index 前 40 ---')
for q in srt[:40]:
    print(q.get('position_index'), q.get('ID'), names.get(li.get(q.get('ID')),'?'), (q.get('Card_Icon') or 'NOICON').split('_')[-1][:18])
