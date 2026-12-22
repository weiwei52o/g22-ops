# -*- coding: utf-8 -*-
import xml.etree.ElementTree as ET, os, collections
P=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
pets=ET.parse(P).getroot().findall('Pet')
IMG=r'D:\MabinogiPotato\data\gfx\image'
def exists_cardtex(ct):
    if not ct: return None
    for ext in ('.dds','.png','.bmp','.tga'):
        for base in (r'D:\MabinogiPotato\data\gfx\image', r'D:\MabinogiPotato\data\gfx\gui'):
            if os.path.exists(os.path.join(base, ct+ext)): return True
    return False
def exists_icon(ci):
    if not ci: return None
    p=ci.replace('/', os.sep)
    return os.path.exists(os.path.join(r'D:\MabinogiPotato', p))
rows=[]
for p in pets:
    rows.append(dict(ID=p.get('ID'), desc=p.get('Init_Desc') or '', icon=exists_icon(p.get('Card_Icon')),
                     tex=exists_cardtex(p.get('Card_Texture')), show=p.get('ShowType'), reb=p.get('RebirthType')))
print('== 按前三位分组 ==')
g=collections.defaultdict(list)
for r in rows: g[r['ID'][:3]].append(r)
for k in sorted(g):
    n=len(g[k]); noicon=sum(1 for r in g[k] if r['icon'] is False or r['icon'] is None)
    notex=sum(1 for r in g[k] if r['tex'] is False or r['tex'] is None)
    print(k, '共%3d'%n, '图标缺%3d'%noicon, '卡面缺%3d'%notex, '|', g[k][0]['desc'][:30], '...' if n>1 else '')
print('== 卡面纹理缺失明细 ==')
for r in rows:
    if r['tex'] is False: print(r['ID'], r['desc'][:40])
print('== ShowType 取值 ==')
print(collections.Counter(r['show'] for r in rows).most_common())
print('== RebirthType 取值 ==')
print(collections.Counter(r['reb'] for r in rows).most_common())
