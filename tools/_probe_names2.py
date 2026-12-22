import sys, zlib, re, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data = open(pack,'rb').read(); ds = pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower() == entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
def load_map(raw):
    t = raw.decode('utf-16') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8-sig')
    m = {}
    for ln in t.split('\n'):
        p = ln.rstrip('\r').split('\t')
        if len(p) >= 2: m[p[0]] = p[1]
    return m
mp = load_map(get(r'local\xml\race.china.txt'))
md = load_map(open(r'D:\MabinogiPotato\data\local\xml\Race.china.txt','rb').read())
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
ids = re.findall(r'<Pet ID = "(\d+)"', desc)
missp = [i for i in ids if i not in mp]
missd = [i for i in ids if i not in md]
print('包内缺名', len(missp), missp[:30])
print('数据目录缺名', len(missd), missd[:30])
# 名称为空或包含 ?
bad = [i for i in ids if mp.get(i,'') in ('', '?')]
print('包内空名', len(bad), bad[:10])
# 抽样显示
for i in ids[:15]:
    print(i, mp.get(i,'<缺>'), '|', md.get(i,'<缺>'))
