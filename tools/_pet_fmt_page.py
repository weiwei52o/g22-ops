import sys, zlib, re, os, struct, xml.etree.ElementTree as ET, collections
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
ROOT=r'D:\MabinogiPotato'
names={}
for l in open(r'D:\g22\_tools\_race_china.txt',encoding='utf-8'):
    m=re.match(r'^(\d+)\t(.+)$', l.strip())
    if m: names[int(m.group(1))]=m.group(2).strip()
p=r'D:\MabinogiPotato\package\470_SQ.pack'; pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
for e in pk['entries']:
    if pp.entry_name(e).lower()==r'db\race.xml':
        txt=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])).decode('utf-16','ignore')
li={m.group(1):int(m.group(2)) for m in re.finditer(r'<Race ID="(\d+)"[^>]*?LocalName="_LT\[xml\.race\.(\d+)\]"', txt)}
pets=ET.parse(os.path.join(ROOT,r'data\db\pet\PetRaceDesc.xml')).getroot().findall('Pet')
def fmt(q):
    ci=q.get('Card_Icon')
    if not ci: return 'NOICON'
    fp=os.path.join(ROOT, ci.replace('/', os.sep))
    if not os.path.exists(fp): return 'MISSING'
    with open(fp,'rb') as f: head=f.read(128)
    if head[:4]!=b'DDS ': return 'NOTDDS'
    return head[84:88].decode('ascii','ignore').strip() or 'RAW'
def pi(q):
    v=q.get('position_index'); return int(v) if v and v.isdigit() else 99999
srt=sorted(pets, key=pi)
c=collections.Counter(fmt(q) for q in srt)
print('格式统计', c.most_common())
print('--- 第一页 36 ---')
for i,q in enumerate(srt[:36]):
    mark='空' if fmt(q)!='DXT1' else '  '
    print('%2d %s %-6s %-10s %s'%(i+1, mark, q.get('position_index'), q.get('ID'), names.get(li.get(q.get('ID')),'?')))
