import re, collections

db_path = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
ris = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml'

itemdb = open(db_path, 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))
print('itemdb 条目', len(have))

txt = open(ris, 'rb').read().decode('utf-16')
sets = re.findall(r'<Set id="(\d+)"\s*>(.*?)</Set>', txt, re.S)
print('随机组数', len(sets))

bad = collections.defaultdict(list)
empty = []
zero = []
for sid, body in sets:
    items = re.findall(r'<Item\s+([^>]*?)/>', body)
    if not items:
        empty.append(sid); continue
    tot = 0.0
    for a in items:
        d = dict(re.findall(r'([\w]+)="([^"]*)"', a))
        try: tot += float(d.get('Rate', 0))
        except Exception: pass
        i = d.get('ItemID')
        if not i:
            m = re.search(r'id:(\d+)', d.get('Arguments', ''))
            i = m.group(1) if m else None
        if i and i not in have:
            bad[i].append(sid)
    if tot <= 0:
        zero.append(sid)

print('引用了 itemdb 里不存在物品的组:', len({s for v in bad.values() for s in v}), '/ 物品种类', len(bad))
for i, s in sorted(bad.items(), key=lambda x: -len(x[1]))[:30]:
    print('  id %-10s %4d 组  例 set=%s' % (i, len(s), s[0]))
print('空组:', len(empty), empty[:8])
print('Rate 合计为0的组:', len(zero), zero[:8])