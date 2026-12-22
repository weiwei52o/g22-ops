import sys, zlib, re, json, html
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp
pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack); data=open(pack,'rb').read(); ds=pk['data_start']
def get(entry):
    for e in pk['entries']:
        if pp.entry_name(e).lower()==entry.lower():
            return zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))

# 1) 561 宠物 ID
desc = get(r'db\pet\petracedesc.xml').decode('utf-16')
pets = re.findall(r'<Pet ID = "(\d+)"', desc)
print('宠物条目', len(pets))

# 2) race.china.txt
cn = {}
for ln in get(r'local\xml\race.china.txt').decode('utf-8-sig').split('\n'):
    p = ln.rstrip('\r').split('\t')
    if len(p) >= 2 and p[0].strip().isdigit():
        cn[p[0].strip()] = p[1]

# 3) db\race.xml
rx = get(r'db\race.xml').decode('utf-16')
races = {}
for m in re.finditer(r'<Race ID="(\d+)"[^>]*>', rx):
    tag = m.group(0)
    d = {'id': m.group(1)}
    for k in ('ClassName', 'EnglishName', 'LocalName', 'StringID'):
        mm = re.search(k + r'="([^"]*)"', tag)
        d[k] = html.unescape(mm.group(1)) if mm else ''
    races[d['id']] = d
print('race.xml 条目', len(races))

# 4) 英文名 -> 已有中文名 索引（只取 LocalName 为 xml.race.<n> 且能查到中文的）
en2cn = {}
for rid, d in races.items():
    mm = re.search(r'xml\.race\.(\d+)', d['LocalName'])
    if not mm: continue
    key = mm.group(1)
    if key in cn and d['EnglishName']:
        en2cn.setdefault(d['EnglishName'].strip().lower(), cn[key])

resolved, unresolved = {}, []
for pid in pets:
    d = races.get(pid, {})
    en = (d.get('EnglishName') or '').strip()
    mm = re.search(r'xml\.race\.(\d+)', d.get('LocalName') or '')
    key = mm.group(1) if mm else None
    if key and key in cn:
        resolved[pid] = (cn[key], '已有同键中文')
    elif en and en.lower() in en2cn:
        resolved[pid] = (en2cn[en.lower()], '英文名同源')
    else:
        unresolved.append((pid, en, d.get('ClassName', '')))
print('已解析', len(resolved), '未解析', len(unresolved))
json.dump({'resolved': resolved, 'unresolved': unresolved}, open(r'D:\g22\_tools\_petnames_step1.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('未解析样例:', unresolved[:25])
