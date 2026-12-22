import sys, zlib, re, html
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
names = {}
for e in pk['entries']:
    names.setdefault(pp.entry_name(e).lower(), e)
def get(entry):
    e = names.get(entry.lower())
    if not e: return None
    return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
blocks = re.findall(r'<Pet ID = "(\d+)"(.*?)/>', desc, re.S)
print('条目', len(blocks))
cn = set()
for ln in get(r'local\xml\race.china.txt').decode('utf-8-sig').split('\n'):
    p = ln.rstrip('\r').split('\t')
    if len(p)>=2 and p[0].strip().isdigit(): cn.add(p[0].strip())
rx = get(r'db\race.xml').decode('utf-16')
keymap = {}
for m in re.finditer(r'<Race ID="(\d+)"[^>]*>', rx):
    mm = re.search(r'LocalName="_LT\[xml\.race\.(\d+)\]"', m.group(0))
    keymap[m.group(1)] = mm.group(1) if mm else None
miss_name = [pid for pid, _ in blocks if keymap.get(pid) and keymap[pid] not in cn]
print('包内缺名宠物', miss_name, [(p, keymap[p]) for p in miss_name])

# 图标检查
import os
noicon, qmark = [], []
for pid, body in blocks:
    m = re.search(r'Card_Icon = "([^"]*)"', body)
    t = re.search(r'Card_Texture = "([^"]*)"', body)
    icon = (m.group(1).strip() if m else '')
    tex = (t.group(1).strip() if t else '')
    if tex.startswith('pet_card_qmark'): qmark.append(pid)
    norm = icon.replace('/', '\\').lower()
    found = norm in names
    if not found:
        # 试 data/material/etc 等
        noicon.append((pid, icon, tex))
print('qmark 卡片', len(qmark))
print('图标缺失', len(noicon))
for x in noicon[:20]: print('  ', x)
