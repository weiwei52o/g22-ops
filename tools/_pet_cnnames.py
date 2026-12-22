import sys, zlib, re, os, xml.etree.ElementTree as ET, collections
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
def get(name):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==name.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
race_txt=get(r'db\race.xml').decode('utf-16','ignore')
loc=open(r'D:\g22\_tools\_race_china.txt',encoding='utf-8').read().split('\n')
names={}
for line in loc:
    m=re.match(r'^(\d+)\t(.*)$', line.strip())
    if m: names[int(m.group(1))]=m.group(2).strip()
# map race id -> local index
localidx={}
for m in re.finditer(r'<Race ID="(\d+)"[^>]*?LocalName="_LT\[xml\.race\.(\d+)\]"', race_txt):
    localidx[m.group(1)]=int(m.group(2))
pets=ET.parse(r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml').getroot().findall('Pet')
rows=[]
for p in pets:
    rid=p.get('ID'); idx=localidx.get(rid)
    cn=names.get(idx, '?') if idx else '?'
    rows.append((rid, cn, p.get('Init_Desc') or ''))
print('总数', len(rows), '缺 race 定义的', sum(1 for r in rows if r[1]=='?'))
cnt=collections.Counter(r[1] for r in rows)
print('中文名种类', len(cnt))
odd=[r for r in rows if re.search(r'妖|魔|怪|鬼|僵尸|骷髅|兽人|哥布林|地精|龙|巨人|精灵|骑士|巫', r[1])]
print('疑似非宠物名字', len(odd))
for r in odd[:80]: print(' ', r[0], r[1], r[2][:25])
