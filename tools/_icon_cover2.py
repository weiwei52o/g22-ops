import os, sys, zlib, re
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
names = {}
for e in pk['entries']: names.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = names.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
blocks = re.findall(r'<Pet ID = "(\d+)"(.*?)/>', desc, re.S)
imgdir = r'D:\MabinogiPotato'
exist, missing = [], []
species = {}
for pid, body in blocks:
    m = re.search(r'Card_Icon = "([^"]*)"', body)
    icon = m.group(1).strip() if m else ''
    rel = icon.replace('/', os.sep)
    p = os.path.join(imgdir, rel)
    ok = os.path.isfile(p)
    (exist if ok else missing).append((pid, icon))
print('图标存在', len(exist), '缺失', len(missing))
print('缺失的图标路径统计:')
from collections import Counter
c = Counter(i for _, i in missing)
for k, v in c.most_common(30): print('  ', v, k)
print('存在的图标路径数:', len(set(i for _, i in exist)))
