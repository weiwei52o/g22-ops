import re, os

itemdb = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))
txt = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml', 'rb').read().decode('utf-16')
sets = re.findall(r'<Set id="(\d+)"\s*>(.*?)</Set>', txt, re.S)
bad_sets = {}
for sid, body in sets:
    miss = []
    for a in re.findall(r'<Item\s+([^>]*?)/>', body):
        d = dict(re.findall(r'([\w]+)="([^"]*)"', a))
        i = d.get('ItemID')
        if not i:
            m = re.search(r'id:(\d+)', d.get('Arguments', ''))
            i = m.group(1) if m else None
        if i and i not in have: miss.append(i)
    if miss: bad_sets[sid] = miss

roots = [r'D:\g22\_newshop\server\GameServer64_ch1\data\script',
         r'D:\g22\_newshop\server\GameServer64_ch1\data\db']
use = {}
pat = re.compile(r'(\d{3,4})')
for root in roots:
    for dp, _, fs in os.walk(root):
        for fn in fs:
            if not (fn.endswith('.mint') or fn.endswith('.xml')): continue
            p = os.path.join(dp, fn)
            if fn == 'RandomItemSet.xml': continue
            raw = open(p, 'rb').read()
            t = None
            for e in ('utf-16', 'utf-8-sig', 'cp949', 'latin-1'):
                try: t = raw.decode(e); break
                except Exception: pass
            if not t: continue
            low = t.lower()
            if 'itemset' not in low: continue
            for ln, line in enumerate(t.split('\n'), 1):
                if line.strip().startswith('//'): continue
                if 'itemset' not in line.lower(): continue
                for m in pat.finditer(line):
                    if m.group(1) in bad_sets:
                        use.setdefault(m.group(1), []).append((os.path.relpath(p, root), ln, line.strip()[:100]))
print('受影响组 90 中，被脚本/配置引用的:', len(use))
for sid, locs in sorted(use.items(), key=lambda x: -len(x[1])):
    print('set %-6s 缺 %d 种物品 引用 %d 处' % (sid, len(bad_sets[sid]), len(locs)))
    for l in locs[:2]: print('     ', l)