import sys, zlib, re, xml.etree.ElementTree as ET
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'; pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
for e in pk['entries']:
    if pp.entry_name(e).lower()==r'db\race.xml':
        txt=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])).decode('utf-16','ignore')
pets={q.get('ID') for q in ET.parse(r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml').getroot().findall('Pet')}
targets={746,747,790,791,2094,2147,2148,2209,2763,2764}
for m in re.finditer(r'<Race ID="(\d+)"[^>]*?ClassName="([^"]*)"[^>]*?LocalName="_LT\[xml\.race\.(\d+)\]"', txt):
    rid, cls, idx = m.group(1), m.group(2), int(m.group(3))
    if idx in targets:
        print(idx, rid, cls, 'IN_PET' if rid in pets else '-')
