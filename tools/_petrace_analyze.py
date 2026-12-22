# -*- coding: utf-8 -*-
import xml.etree.ElementTree as ET, collections, os, json
P=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
tree=ET.parse(P); root=tree.getroot()
pets=root.findall('Pet')
print('条目', len(pets))
keysets=collections.Counter()
for p in pets: keysets[tuple(sorted(p.attrib.keys()))]+=1
print('不同属性组合数', len(keysets))
base=None
for k,c in keysets.most_common():
    print(c, len(k), k[:8], '...' if len(k)>8 else '')
# pick the most common keyset as "full"
full=max(keysets, key=lambda k: keysets[k])
def missing(p): return [k for k in full if k not in p.attrib]
odd=[p for p in pets if missing(p)]
print('缺字段条目', len(odd))
for p in odd[:15]:
    print(p.get('ID'), p.get('Init_Desc'), '缺', missing(p))
print('--- 空 Card_Mesh / Card_Texture / Card_Icon ---')
for p in pets:
    if not p.get('Card_Mesh') or not p.get('Card_Texture') or not p.get('Card_Icon'):
        print(p.get('ID'), repr(p.get('Card_Mesh')), repr(p.get('Card_Texture')), repr(p.get('Card_Icon')), p.get('Init_Desc'))
print('--- position_index 分布 ---')
pi=collections.Counter(p.get('position_index') for p in pets)
print(pi.most_common(10))
print('--- 关键字 ---')
for kw in ['임프','스켈레톤','요정','거미','펫','파트너']:
    hits=[p for p in pets if kw in (p.get('Init_Desc') or '')]
    print(kw, len(hits))
    for p in hits[:12]: print('   ', p.get('ID'), p.get('Init_Desc'))
