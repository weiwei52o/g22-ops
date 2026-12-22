# -*- coding: utf-8 -*-
r"""体检：宠物名字本地化是否缺键。
本地 local\xml\Race.china.txt（9701 行） vs 包内 race.china.txt（10261 行），
再拿客户端 race.xml 把每个宠物 ID 的 LocalName 键查出来，看哪些键在本地缺失。
"""
import re, io, os

LOCAL = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
PACK  = r'D:\g22\_tools\_extract\race.china.pack.txt'
RACE  = r'D:\g22\_tools\_extract\client_race.xml'
PET   = r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'


def load_kt(path):
    raw = open(path, 'rb').read()
    if raw[:2] == b'\xff\xfe':
        txt = raw.decode('utf-16')
    elif raw[:3] == b'\xef\xbb\xbf':
        txt = raw[3:].decode('utf-8')
    else:
        try:
            txt = raw.decode('utf-8')
        except UnicodeDecodeError:
            txt = raw.decode('utf-16')
    d = {}
    for ln in txt.replace('\r\n', '\n').split('\n'):
        if '\t' in ln:
            k, v = ln.split('\t', 1)
            d[k.strip()] = v.strip()
    return d, txt


local, _ = load_kt(LOCAL)
pack, _ = load_kt(PACK)
print('本地键数 %d ；包内键数 %d ；本地缺 %d 个；本地独有 %d 个'
      % (len(local), len(pack), len(set(pack) - set(local)), len(set(local) - set(pack))))

# race.xml：ID -> (LocalName, EnglishName, ClassName)
raw = open(RACE, 'rb').read()
txt = raw.decode('utf-16', 'ignore') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8', 'ignore')
races = {}
for m in re.finditer(r'<Race\b[^>]*>', txt):
    tag = m.group(0)
    rid = re.search(r'\bID\s*=\s*"(\d+)"', tag)
    if not rid:
        continue
    races[rid.group(1)] = dict(
        Local=re.search(r'LocalName\s*=\s*"([^"]*)"', tag),
        En=re.search(r'EnglishName\s*=\s*"([^"]*)"', tag),
        Cls=re.search(r'ClassName\s*=\s*"([^"]*)"', tag),
    )
print('race.xml 条目 %d' % len(races))

pets = re.findall(r'<Pet\b[^>]*?/>', open(PET, 'rb').read().decode('utf-16'))
print('当前客户端宠物表 %d 条' % len(pets))

missing_local, missing_everywhere, badkey, norace = [], [], [], []
for p in pets:
    pid = re.search(r'ID\s*=\s*"(\d+)"', p).group(1)
    r = races.get(pid)
    if not r:
        norace.append(pid)
        continue
    key = ''
    if r['Local']:
        mm = re.match(r'_LT\[([^\]]+)\]', r['Local'].group(1))
        if mm:
            key = re.sub(r'^xml\.race\.', '', mm.group(1))
    if not key:
        badkey.append(pid)
        continue
    if key not in local:
        if key in pack:
            missing_local.append((pid, key, pack[key]))
        else:
            missing_everywhere.append((pid, key))

print('--- 本地缺但包内有（可直接补）：%d 条 ---' % len(missing_local))
for x in missing_local[:40]:
    print('  ', x)
print('--- 包内也没有（需自造译文）：%d 条 ---' % len(missing_everywhere))
for x in missing_everywhere[:40]:
    print('  ', x, '| En:', (races[x[0]]['En'].group(1) if races[x[0]]['En'] else ''))
print('--- race.xml 里找不到同名 race（名字来自别处）：%d 条 ---' % len(norace))
print('  ', norace[:30])
print('--- LocalName 不是 _LT 键：%d 条 ---' % len(badkey))
print('  ', badkey[:30])

with io.open(r'D:\g22\_tools\宠物名字缺键_20261201.txt', 'w', encoding='utf-8') as f:
    f.write('本地缺但包内有 %d 条\n' % len(missing_local))
    for pid, key, name in missing_local:
        f.write('%s\t%s\t%s\n' % (pid, key, name))
    f.write('\n包内也没有 %d 条\n' % len(missing_everywhere))
    for pid, key in missing_everywhere:
        en = races[pid]['En'].group(1) if races[pid]['En'] else ''
        cls = races[pid]['Cls'].group(1) if races[pid]['Cls'] else ''
        f.write('%s\t%s\t%s\t%s\n' % (pid, key, en, cls))

