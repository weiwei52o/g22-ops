# -*- coding: utf-8 -*-
"""以“能开服包”的 PetRaceDesc 为基准，把其余宠物表裁剪成同一批宠物 ID，保证表间零孤儿"""
import os, shutil
import xml.etree.ElementTree as ET

D = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
SRC = r'D:\g22\_newshop\server\LoginServer64\data\db\Pet\PetRaceDesc.xml'

def load(p):
    raw = open(p, 'rb').read()
    return raw[2:].decode('utf-16-le') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8')

def save(p, text):
    open(p, 'wb').write(b'\xff\xfe' + text.encode('utf-16-le'))

# 1) 基准 ID 集（来自能开服包的 desc）
base = ET.fromstring(load(SRC).lstrip('\ufeff'))
ids = [e.get('ID') or e.get('id') for e in base if e.tag == 'Pet']
idset = set(i for i in ids if i)
print('基准宠物数:', len(idset))

# 2) 备份并复制 desc
desc = os.path.join(D, 'PetRaceDesc.xml')
if not os.path.exists(desc + '.bak_before_align'):
    shutil.copyfile(desc, desc + '.bak_before_align')
shutil.copyfile(SRC, desc)
print('desc 已对齐到包内版本')

# 3) 其余表裁剪
jobs = [
    ('PetAgeTable.xml',   'Pet',  'ID'),
    ('PetColorSet.xml',   'Pet',  'id'),
    ('PetSkillTable.xml', 'Pet',  'ID'),
]
for fname, tag, attr in jobs:
    p = os.path.join(D, fname)
    if not os.path.exists(p + '.bak_align'):
        shutil.copyfile(p, p + '.bak_align')
    root = ET.fromstring(load(p).lstrip('\ufeff'))
    total = removed = 0
    for child in list(root):
        if child.tag != tag:
            continue
        total += 1
        pid = child.get(attr) or child.get('ID') or child.get('id')
        if pid not in idset:
            root.remove(child)
            removed += 1
    save(p, ET.tostring(root, encoding='unicode'))
    print(f'{fname}: 原 {total} 条 -> 保留 {total-removed} 条')

# 4) Generation：按 Generation 元素裁剪
p = os.path.join(D, 'PetGenerationTable.xml')
if not os.path.exists(p + '.bak_align'):
    shutil.copyfile(p, p + '.bak_align')
root = ET.fromstring(load(p).lstrip('\ufeff'))
tot = rem = 0
for desc_node in root.iter():
    for child in list(desc_node):
        if child.tag == 'Generation':
            tot += 1
            if child.get('Pet_ID') not in idset:
                desc_node.remove(child)
                rem += 1
save(p, ET.tostring(root, encoding='unicode'))
print(f'PetGenerationTable: 原 {tot} 条 -> 保留 {tot-rem} 条')

# 5) Rebirth：按 Card 元素裁剪（Card ID 即宠物 ID）
p = os.path.join(D, 'PetRebirthTable.xml')
if not os.path.exists(p + '.bak_align'):
    shutil.copyfile(p, p + '.bak_align')
root = ET.fromstring(load(p).lstrip('\ufeff'))
tot = rem = 0
for child in list(root):
    if child.tag == 'Card':
        tot += 1
        if child.get('ID') not in idset:
            root.remove(child)
            rem += 1
save(p, ET.tostring(root, encoding='unicode'))
print(f'PetRebirthTable: 原 {tot} 条 -> 保留 {tot-rem} 条')
print('对齐完成')
