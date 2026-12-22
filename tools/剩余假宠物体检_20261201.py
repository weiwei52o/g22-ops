# -*- coding: utf-8 -*-
r"""体检剩余宠物：还有哪些是"创建不起来"的（无外形/无卡图/模型缺失）。"""
import re, collections, os

PET = r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
RACE = r'D:\g22\_tools\_extract\client_race.xml'

t = open(PET, 'rb').read().decode('utf-16')
pets = re.findall(r'<Pet\b[^>]*?/>', t)


def a(s, n):
    m = re.search(n + r'\s*=\s*"([^"]*)"', s)
    return m.group(1) if m else ''


print('总条目 %d' % len(pets))
c = collections.Counter(a(x, 'Type_shape') for x in pets)
print('Type_shape 分布: %s' % dict(sorted(c.items(), key=lambda kv: kv[0])))

noicon = [x for x in pets if not a(x, 'Card_Icon').strip()]
print('\nCard_Icon 为空: %d 条' % len(noicon))
for x in noicon:
    print('   ID=%s shape=%s desc=%s' % (a(x, 'ID'), a(x, 'Type_shape'),
          a(x, 'Init_Desc')[:30].encode('unicode_escape').decode()))

zero = [x for x in pets if a(x, 'Type_shape') == '0']
print('\nType_shape=0: %d 条' % len(zero))

# 卡图文件是否存在（本地 data 或包内索引）
idx = r'D:\g22\_tools\pack_tools\_pack_index.txt'
names = set()
if os.path.exists(idx):
    for ln in open(idx, encoding='utf-8', errors='ignore'):
        names.add(ln.strip().lower())

miss_card = []
if names:
    for x in pets:
        ic = a(x, 'Card_Icon').strip().replace('/', '\\').lower()
        if not ic:
            continue
        if ic.startswith('data\\'):
            rel = ic[len('data\\'):]
        else:
            rel = ic
        on_disk = os.path.exists(os.path.join(r'D:\MabinogiPotato\data', rel))
        in_pack = (ic in names) or (rel in names)
        if not on_disk and not in_pack:
            miss_card.append((a(x, 'ID'), ic))
    print('\n卡图既不在本地也不在包内: %d 条' % len(miss_card))
    for m in miss_card:
        print('   ', m)
else:
    print('\n（无包索引，跳过卡图存在性检查）')

# 每只宠物的 race 模型
raw = open(RACE, 'rb').read()
txt = raw.decode('utf-16', 'ignore') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8', 'ignore')
races = {}
for m in re.finditer(r'<Race\b[^>]*>', txt):
    tag = m.group(0)
    rid = re.search(r'\bID\s*=\s*"(\d+)"', tag)
    if not rid:
        continue
    dm = re.search(r'DefaultMesh\s*=\s*"([^"]*)"', tag)
    races[rid.group(1)] = dm.group(1) if dm else ''

nomesh = [(a(x, 'ID'), races.get(a(x, 'ID'), None)) for x in pets]
nomesh = [p for p in nomesh if p[1] == '']
print('\nrace 里没有 DefaultMesh 的宠物: %d 条' % len(nomesh))
for p in nomesh[:20]:
    print('   ', p)
