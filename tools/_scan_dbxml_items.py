import os, re, collections

dbdir = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
itemdb = open(os.path.join(dbdir, 'itemdb.xml'), 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))
print('itemdb', len(have))

pat_itemid = re.compile(r'ItemID="(\d+)"')
skip = {'itemdb.xml', 'RandomItemSet.xml'}

report = []
tot_miss = collections.Counter()
for dp, _, fs in os.walk(dbdir):
    for fn in sorted(fs):
        if not fn.lower().endswith('.xml') or fn in skip: continue
        p = os.path.join(dp, fn)
        raw = open(p, 'rb').read()
        t = None
        for e in ('utf-8-sig', 'utf-16', 'cp949'):
            try:
                t = raw.decode(e); break
            except Exception: pass
        if not t or 'ItemID' not in t: continue
        ids = pat_itemid.findall(t)
        miss = [i for i in ids if i not in have]
        if miss:
            uniq = sorted(set(miss))
            report.append((os.path.relpath(p, dbdir), len(ids), len(miss), len(uniq), uniq[:6]))
            for i in uniq: tot_miss[i] += 1

report.sort(key=lambda x: -x[2])
print('含"引用了不存在物品"的配置文件:', len(report))
for r in report[:25]:
    print('  %-45s 引用%-6d 缺%-5d 种类%-4d 例:%s' % (r[0], r[1], r[2], r[3], ','.join(r[4])))