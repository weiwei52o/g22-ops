import os, re, collections

sc = r'D:\g22\_newshop\server\GameServer64_ch1\data\script'
itemdb = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))

add_item = re.compile(r'AddItem\s*\(\s*[^,()]+,\s*(?:`-id(\d+)`|(\d+))')
files = 0
missing = collections.defaultdict(list)
tot = 0
for dirpath, _, fs in os.walk(sc):
    for fn in fs:
        if not fn.endswith('.mint'): continue
        p = os.path.join(dirpath, fn)
        raw = open(p, 'rb').read()
        txt = None
        for enc in ('utf-16', 'utf-8-sig', 'cp949'):
            try: txt = raw.decode(enc); break
            except Exception: continue
        if txt is None: continue
        files += 1
        for ln, line in enumerate(txt.split('\n'), 1):
            s = line.strip()
            if s.startswith('//'): continue
            for m in add_item.finditer(line):
                i = m.group(1) or m.group(2)
                tot += 1
                if i not in have:
                    missing[i].append((os.path.relpath(p, sc), ln))
print('扫描脚本', files, '个，AddItem 调用', tot, '次')
print('售卖的物品 id 在 itemdb 里不存在:', len(missing), '种')
for i, locs in sorted(missing.items(), key=lambda x: -len(x[1]))[:40]:
    print('  id %-8s %2d 处  例: %s:%d' % (i, len(locs), locs[0][0], locs[0][1]))