import sys, zlib, json
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pk = pp.read_pack(r'D:\MabinogiPotato\package\470_SQ.pack'); data=open(r'D:\MabinogiPotato\package\470_SQ.pack','rb').read(); ds=pk['data_start']
nm = {}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = nm.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
def parse(raw, enc):
    t = raw.decode(enc, errors='ignore'); m = {}
    for ln in t.split('\n'):
        p = ln.rstrip('\r').split('\t')
        if len(p) >= 2 and p[0].strip().isdigit(): m[p[0].strip()] = p[1]
    return t, m
tp, mp = parse(get(r'local\xml\race.china.txt'), 'utf-8-sig')
td, md = parse(open(r'D:\MabinogiPotato\data\local\xml\Race.china.txt','rb').read(), 'utf-16')
print('包独有键', len(set(mp) - set(md)), '| data 独有键', len(set(md) - set(mp)))
for k in ['5570','5571','5923','7841']:
    print(k, '包:', mp.get(k), '| data:', md.get(k))
names = json.load(open(r'D:\g22\_tools\_petid_names.json', encoding='utf-8'))['map']
print('490088 =>', names.get('490088'), '| 490089 =>', names.get('490089'))
print('文件名大小写条目:', [pp.entry_name(e) for e in pk['entries'] if pp.entry_name(e).lower()=='local\\xml\\race.china.txt'])
