import re, collections

db_path = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
ris = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml'

itemdb = open(db_path, 'rb').read().decode('utf-8-sig')
have = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', itemdb))
print('itemdb 条目', len(have))

raw = open(ris, 'rb').read()
txt = None
for enc in ('utf-8-sig', 'utf-16'):
    try:
        txt = raw.decode(enc); break
    except Exception:
        pass
print('RandomItemSet 解码', enc, '大小', len(raw))

# 结构：<RandomItemSet ID="x" ...> <Item ID="y" Weight="w" .../> ... </RandomItemSet>
sets = re.findall(r'<RandomItemSet\s+([^>]*)>(.*?)</RandomItemSet>', txt, re.S)
print('随机组数', len(sets))

bad_items = collections.defaultdict(list)   # itemid -> [setid]
empty_sets = []
zero_weight = []
for attrs, body in sets:
    sid = (re.search(r'ID="([^"]+)"', attrs) or [None, '?'])[1]
    items = re.findall(r'<Item\s+([^>]*)/>', body)
    if not items:
        # 可能没有 Item 子节点
        empty_sets.append(sid)
        continue
    tot = 0
    for a in items:
        d = dict(re.findall(r'([\w]+)="([^"]*)"', a))
        i = d.get('ID') or d.get('ItemID')
        w = d.get('Weight', '0')
        try: tot += float(w)
        except Exception: pass
        if i and i not in have:
            bad_items[i].append(sid)
    if tot <= 0:
        zero_weight.append(sid)

print('组内引用 itemdb 不存在的物品:', len(bad_items), '种')
for i, s in sorted(bad_items.items(), key=lambda x: -len(x[1]))[:30]:
    print('  id %-10s 出现于 %d 个组  例 set=%s' % (i, len(s), s[0]))
print('空组(无Item):', len(empty_sets), empty_sets[:10])
print('权重合计为0的组:', len(zero_weight), zero_weight[:10])