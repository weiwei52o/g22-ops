import re, os

def ids(path, enc):
    t = open(path, 'rb').read().decode(enc)
    return set(re.findall(r'<Mabi_Item\s+ID="(\d+)"', t))

srv = ids(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'utf-8-sig')
p470 = ids(r'D:\G22_DIAG\_pack470_itemdb.xml', 'utf-16')
print('服务端 itemdb', len(srv))
print('470 pack  ', len(p470))

txt = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml', 'rb').read().decode('utf-16')
sets = re.findall(r'<Set id="(\d+)"\s*>(.*?)</Set>', txt, re.S)
need = set()
for sid, body in sets:
    for a in re.findall(r'<Item\s+([^>]*?)/>', body):
        d = dict(re.findall(r'([\w]+)="([^"]*)"', a))
        i = d.get('ItemID')
        if not i:
            m = re.search(r'id:(\d+)', d.get('Arguments', ''))
            i = m.group(1) if m else None
        if i: need.add(i)

miss = need - srv
print('掉落表引用物品总数', len(need), ' 服务端缺', len(miss))
print('其中 470 pack 里有', len(miss & p470))
print('470 也缺的:', sorted(miss - p470)[:20], '共', len(miss - p470))
print('srv 有而 470 无的条数:', len(srv - p470))