# -*- coding: utf-8 -*-
"""宠物格子体检 2：把服务端 PetRaceDesc 里每个宠物引用的 Card_Icon / Card_Mesh / Card_Texture
拿去五个 pack + 客户端 data 目录里核对，找出「引用了但文件不存在」的，就是界面空白/花屏的根因。"""
import os, re, sys, csv
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from mabipack import Pack

CLIENT = r'D:\MabinogiPotato'
PKG = os.path.join(CLIENT, 'package')
PD = r'D:\g22\server_yd\server\LoginServer64\data\db\Pet\PetRaceDesc.xml'
OUT = r'D:\g22\_tools\宠物引用体检_20261201.csv'

# 1) 收集五个包的条目名
packset = set()
for fn in os.listdir(PKG):
    if not fn.lower().endswith('.pack'):
        continue
    try:
        p = Pack(os.path.join(PKG, fn))
        for e in p.entries:
            packset.add(e.path.replace('\\', '/').lower())
        p.close()
    except Exception as ex:
        print('跳过', fn, ex)
print('包内条目(去重):', len(packset))

# 2) 本地 data 目录
locset = set()
for root, _, files in os.walk(os.path.join(CLIENT, 'data')):
    for f in files:
        locset.add(os.path.relpath(os.path.join(root, f), CLIENT).replace('\\', '/').lower())
print('本地 data 文件:', len(locset))


def exists(p):
    if not p:
        return None
    k = p.strip().replace('\\', '/').lower()
    return (k in packset) or (k in locset)


# 3) 读表
txt = open(PD, 'rb').read().decode('utf-16-le', 'ignore')
rows = [dict(re.findall(r'(\w+)\s*=\s*"([^"]*)"', r)) for r in re.findall(r'<Pet\b[^>]*>', txt)]
print('宠物条目:', len(rows))

res = []
miss_icon = []
for r in rows:
    icon, mesh, tex = r.get('Card_Icon', ''), r.get('Card_Mesh', ''), r.get('Card_Texture', '')
    ei, em, et = exists(icon), exists(mesh), exists(tex)
    res.append(dict(ID=r['ID'], position_index=r.get('position_index', ''),
                    Type_shape=r.get('Type_shape', ''), 图标路径=icon.strip(), 图标存在=ei,
                    模型路径=mesh.strip(), 模型存在=em, 贴图路径=tex.strip(), 贴图存在=et,
                    名字=r.get('Init_Desc', '')[:30]))
    if icon.strip() and ei is False:
        miss_icon.append((r['ID'], icon.strip()))

print('引用图标但文件不存在:', len(miss_icon))
for x in miss_icon[:15]:
    print('  ', x)

# 4) 按格子统计
slot = {}
for r in res:
    slot.setdefault(r['position_index'], []).append(r)
bad_slots = [p for p, rs in slot.items() if not any(r['图标存在'] for r in rs)]
print('整格没有任何可用图标的格子数:', len(bad_slots), bad_slots[:20])
print('总格子数:', len(slot))

with open(OUT, 'w', newline='', encoding='utf-8-sig') as f:
    w = csv.DictWriter(f, fieldnames=list(res[0].keys()))
    w.writeheader()
    w.writerows(res)
print('CSV:', OUT)
