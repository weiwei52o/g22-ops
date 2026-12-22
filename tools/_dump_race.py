import sys, zlib, re, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
p=r'D:\MabinogiPotato\package\470_SQ.pack'
pk=pp.read_pack(p); data=open(p,'rb').read(); ds=pk['data_start']
def get(name):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==name.lower():
            raw=zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
            return raw
for n in (r'db\pet\petracedesc.xml', r'db\race.xml'):
    raw=get(n); print(n, len(raw))
    open(os.path.join(r'D:\g22\_tools','_pk_'+n.split('\\')[-1]),'wb').write(raw)
raw=get(r'db\race.xml'); txt=raw.decode('utf-16', 'ignore')
for rid in ('200001','640101','730201','490122'):
    m=re.search(r'<Race\s[^>]*ID\s*=\s*"%s"[^>]*>'%rid, txt)
    print('\n==',rid,'==')
    print(m.group(0)[:900] if m else '未找到')
