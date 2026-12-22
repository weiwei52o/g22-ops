import sys, zlib, re, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
nm = {}
for e in pk['entries']: nm.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = nm.get(entry.lower())
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed'])) if e else None
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
blocks = re.findall(r'<Pet ID = "(\d+)"(.*?)/>', desc, re.S)
sus = []
for pid, body in blocks:
    m = re.search(r'Card_Icon = "([^"]*)"', body)
    icon = m.group(1).strip() if m else ''
    name = os.path.basename(icon).lower()
    if name in ('gui_miniportrait_card_pet_unknown.dds',) or 'unknown' in name:
        sus.append((pid, icon))
print('指向 unknown 占位图:', len(sus), sus[:20])
# 所有被引用的图标文件名
from collections import Counter
c = Counter(os.path.basename(re.search(r'Card_Icon = "([^"]*)"', b).group(1).strip()).lower() for _, b in blocks)
print('引用图标数', len(c))
for k, v in c.most_common(6): print('  ', v, k)
