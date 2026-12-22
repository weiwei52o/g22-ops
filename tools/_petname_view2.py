import sys, zlib, re, html
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
pets = re.findall(r'<Pet ID = "(\d+)"', desc)
print('宠物 ID 最小/最大', min(int(x) for x in pets), max(int(x) for x in pets))
cn = set()
for ln in get(r'local\xml\race.china.txt').decode('utf-8-sig').split('\n'):
    p = ln.rstrip('\r').split('\t')
    if len(p) >= 2 and p[0].strip().isdigit(): cn.add(p[0].strip())
print('宠物 ID 与现表同键命中数', sum(1 for x in pets if x in cn))
rx = get(r'db\race.xml').decode('utf-16')
for pid in ['200001','200101','490344']:
    m = re.search(r'<Race ID="%s"[^>]*>' % pid, rx)
    tag = m.group(0)
    for k in ('ClassName','EnglishName','LocalName'):
        mm = re.search(k+r'="([^"]*)"', tag)
        print(pid, k, html.unescape(mm.group(1)) if mm else None)
print('--- 宠物ID 100199 以下的 ---', [x for x in pets if int(x) < 100200][:10])
