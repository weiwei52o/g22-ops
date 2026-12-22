import sys, zlib, re, os, json, html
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
pets = re.findall(r'<Pet ID = "(\d+)"', desc)
rx = get(r'db\race.xml').decode('utf-16')
keymap, cnname, en = {}, {}, {}
for m in re.finditer(r'<Race ID="(\d+)"[^>]*>', rx):
    tag = m.group(0); rid = m.group(1)
    lm = re.search(r'LocalName="_LT\[xml\.race\.(\d+)\]"', tag)
    keymap[rid] = lm.group(1) if lm else None
    em = re.search(r'EnglishName="([^"]*)"', tag)
    en[rid] = html.unescape(em.group(1)) if em else ''
# 中文名来源：data 目录那份（键最全）
raw = open(r'D:\MabinogiPotato\data\local\xml\Race.china.txt','rb').read()
txt = raw.decode('utf-16' if raw[:2]==b'\xff\xfe' else 'utf-8-sig', errors='ignore')
cn = {}
order = []
for ln in txt.split('\n'):
    p = ln.rstrip('\r').split('\t')
    if len(p)>=2 and p[0].strip().isdigit():
        cn[p[0].strip()] = p[1].strip()
out, miss = {}, []
for pid in pets:
    k = keymap.get(pid)
    if k and k in cn and cn[k]:
        out[pid] = cn[k]
    else:
        miss.append((pid, k, en.get(pid,'')))
print('可汉化', len(out), '缺', len(miss))
print('缺样例', miss[:10])
from collections import Counter
print('名字去重后', len(set(out.values())))
json.dump({'map': out, 'miss': miss}, open(r'D:\g22\_tools\_petid_names.json','w',encoding='utf-8'), ensure_ascii=False, indent=1)
for p in list(out)[:20]: print(p, out[p])
print('--- 前 5 项文件字节检查 ---')
print('data 文件头', raw[:8], '行结束样例', repr(txt[:30]))
