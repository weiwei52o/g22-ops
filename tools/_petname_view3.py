import sys, zlib, re, html
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
def load(raw):
    m = {}
    for ln in raw.split('\n'):
        p = ln.rstrip('\r').split('\t')
        if len(p) >= 2 and p[0].strip().isdigit(): m[p[0].strip()] = p[1]
    return m
cn_pack = load(get(r'local\xml\race.china.txt').decode('utf-8-sig'))
raw2 = open(r'D:\MabinogiPotato\data\local\xml\Race.china.txt','rb').read()
cn_data = load(raw2.decode('utf-16' if raw2[:2]==b'\xff\xfe' else 'utf-8-sig', errors='ignore'))
rx = get(r'db\race.xml').decode('utf-16')
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
pets = re.findall(r'<Pet ID = "(\d+)"', desc)
keys = {}
for pid in pets:
    m = re.search(r'<Race ID="%s"[^>]*>' % pid, rx)
    if m:
        mm = re.search(r'LocalName="_LT\[xml\.race\.(\d+)\]"', m.group(0))
        keys[pid] = mm.group(1) if mm else None
miss_pack = [p for p,k in keys.items() if k and k not in cn_pack]
miss_data = [p for p,k in keys.items() if k and k not in cn_data]
print('包内键数', len(cn_pack), 'data 键数', len(cn_data))
print('宠物在包内缺名', len(miss_pack), '在 data 缺名', len(miss_data))
print('样例缺', [(p, keys[p]) for p in miss_data[:10]])
for k in ['2695','284','10944','9780']:
    print(k, '包:', cn_pack.get(k), '| data:', cn_data.get(k))
