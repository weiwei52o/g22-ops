import os, re, collections

sc_root = r'D:\g22\_newshop\server\GameServer64_ch1\data\script'
itemdb = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))
print('itemdb 物品数', len(have))

# 抓脚本里所有 additemex( id : N ) / giveitem 之类
pat_ids = re.compile(r'(?:additemex|additem|giveitem|AddItemEx)\s*\(\s*id\s*:\s*(\d+)', re.I)
missing = collections.defaultdict(set)
files = 0
for dirpath, _, fs in os.walk(sc_root):
    for fn in fs:
        if not fn.endswith('.mint'):
            continue
        p = os.path.join(dirpath, fn)
        raw = open(p, 'rb').read()
        txt = None
        for enc in ('utf-16', 'utf-8-sig', 'cp949'):
            try:
                txt = raw.decode(enc); break
            except Exception: continue
        if txt is None: continue
        files += 1
        for i in pat_ids.findall(txt):
            if i not in have:
                missing[i].add(os.path.relpath(p, sc_root))
print('扫描脚本', files, '个')
print('引用了不存在物品 id 的数量:', len(missing))
for i, fl in sorted(missing.items(), key=lambda x: -len(x[1]))[:60]:
    print('  id', i, '出现在', len(fl), '个脚本:', list(fl)[:3])