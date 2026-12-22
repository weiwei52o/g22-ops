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
hits=[]
for q in pets:
    rid=q.get('ID'); cn=names.get(li.get(rid),'?')
    if '男妖' in cn: hits.append((rid,cn,(q.get('Init_Desc') or '')[:30], li.get(rid)))
print('男妖条目', len(hits))
for h in hits: print(h)
# also list all names with 妖
only=[(q.get('ID'), names.get(li.get(q.get('ID')),'?')) for q in pets if '妖' in names.get(li.get(q.get('ID')),'')]
print('带妖的', len(only))
for h in only[:40]: print(h)
