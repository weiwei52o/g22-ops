import sys, zlib, re, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data = open(pack,'rb').read(); ds = pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower() == entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
raw = get(r'local\xml\race.china.txt')
print('包内 race.china.txt', len(raw), 'B, 前2字节', raw[:2])
txt = raw.decode('utf-16') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8')
lines = txt.split('\n')
print('行数', len(lines))
for ln in lines[:5]:
    print(repr(ln[:120]))
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
ids = re.findall(r'<Pet ID = "(\d+)"', desc)
print('宠物条目', len(ids))
# 建 key->name 映射
m = {}
for ln in lines:
    s = ln.strip()
    if not s: continue
    parts = s.split('\t')
    if len(parts) >= 2:
        m[parts[0]] = parts[1]
print('键数', len(m))
miss = [i for i in ids if ('xml.race.'+i) not in m or m.get('xml.race.'+i, '') in ('', '?')]
print('desc里缺名字键/空名', len(miss), miss[:20])
# 数据目录那份对比
dp = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
if os.path.exists(dp):
    r2 = open(dp,'rb').read()
    t2 = r2.decode('utf-16') if r2[:2]==b'\xff\xfe' else r2.decode('utf-8')
    m2 = {}
    for ln in t2.split('\n'):
        p = ln.strip().split('\t')
        if len(p)>=2: m2[p[0]] = p[1]
    print('数据目录那份', len(r2), 'B 键数', len(m2))
else:
    print('数据目录没有 Race.china.txt')
