import re, os, subprocess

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
print('受影响组数', len(bad_sets))

# 在脚本里找这些组的引用
sc = r'D:\g22\_newshop\server\GameServer64_ch1\data\script'
use = {}
pat = re.compile(r'\b(?:itemset|randomitemset|droptable|RandomItemSet)\D{0,12}(\d+)\b', re.I)
for dp, _, fs in os.walk(sc):
    for fn in fs:
        if not fn.endswith('.mint'): continue
        p = os.path.join(dp, fn)
        raw = open(p, 'rb').read()
        t = None
        for e in ('utf-16', 'utf-8-sig', 'cp949'):
            try: t = raw.decode(e); break
            except Exception: pass
        if not t: continue
        for ln, line in enumerate(t.split('\n'), 1):
            if line.strip().startswith('//'): continue
            for m in pat.finditer(line):
                sid = m.group(1)
                if sid in bad_sets:
                    use.setdefault(sid, []).append((os.path.relpath(p, sc), ln))
print('被脚本实际引用的坏组:', len(use))
for sid, locs in sorted(use.items(), key=lambda x: -len(x[1]))[:20]:
    print('  set %-6s 缺物品 %s  引用 %d 处  例 %s:%d' % (sid, ','.join(bad_sets[sid][:3]), len(locs), locs[0][0], locs[0][1]))