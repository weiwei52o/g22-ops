import re, os

def read16(p):
    b = open(p, 'rb').read()
    return b[2:].decode('utf-16-le', 'ignore') if b[:2] == b'\xff\xfe' else b.decode('utf-8', 'ignore')

race = read16(r'D:\g22\server_yd\server\LoginServer64\data\db\Race.xml')
race_ids = set(re.findall(r'ID\s*=\s*"(\d+)"', race))
print('Race.xml ID 数:', len(race_ids))

pdir = r'D:\g22\server_yd\server\LoginServer64\data\db\Pet'
for fn in sorted(os.listdir(pdir)):
    if not fn.lower().endswith('.xml'):
        continue
    p = os.path.join(pdir, fn)
    t = read16(p)
    # 找所有 <Xxx ID = "nnn" ...> 的元素
    ids = re.findall(r'<(\w+)\s+[^>]*?ID\s*=\s*"(\d+)"', t)
    bad = {}
    for tag, i in ids:
        if i not in race_ids:
            bad.setdefault(tag, set()).add(i)
    total = len(ids)
    if bad:
        print(f'\n{fn}: 元素 {total} 个，坏引用:')
        for tag, s in bad.items():
            print(f'   <{tag}> 缺 {len(s)} 个: {sorted(s)[:12]}')
    else:
        print(f'{fn}: 元素 {total} 个，全部匹配 ✔')
