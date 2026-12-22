# -*- coding: utf-8 -*-
r"""列出剩余可疑条目明细：Type_shape=0 的 10 条 + 无卡图的 7 条。"""
import re, os

PET = r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
RACE = r'D:\g22\_tools\_extract\client_race.xml'
NAMES = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'

t = open(PET, 'rb').read().decode('utf-16')
pets = re.findall(r'<Pet\b[^>]*?/>', t)


def a(s, n):
    m = re.search(n + r'\s*=\s*"([^"]*)"', s)
    return m.group(1) if m else ''


raw = open(NAMES, 'rb').read()
names = {}
for ln in raw.decode('utf-16').replace('\r\n', '\n').split('\n'):
    if '\t' in ln:
        k, v = ln.split('\t', 1)
        names[k.strip()] = v.strip()

raw = open(RACE, 'rb').read()
txt = raw.decode('utf-16', 'ignore') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8', 'ignore')
races = {}
for m in re.finditer(r'<Race\b[^>]*>', txt):
    tag = m.group(0)
    rid = re.search(r'\bID\s*=\s*"(\d+)"', tag)
    if not rid:
        continue
    loc = re.search(r'LocalName\s*=\s*"([^"]*)"', tag)
    en = re.search(r'EnglishName\s*=\s*"([^"]*)"', tag)
    dm = re.search(r'DefaultMesh\s*=\s*"([^"]*)"', tag)
    races[rid.group(1)] = (loc.group(1) if loc else '', en.group(1) if en else '', dm.group(1) if dm else '')


def nice(pid):
    loc, en, dm = races.get(pid, ('', '', ''))
    key = ''
    m = re.match(r'_LT\[([^\]]+)\]', loc)
    if m:
        key = re.sub(r'^xml\.race\.', '', m.group(1))
    zh = names.get(key, '')
    return zh, en, dm


def show(sel, title):
    print('\n===== %s (%d 条) =====' % (title, len(sel)))
    for x in sel:
        pid = a(x, 'ID')
        zh, en, dm = nice(pid)
        icon = a(x, 'Card_Icon').strip()
        icon_ok = '-'
        if icon:
            rel = icon[len('data\\'):] if icon.lower().startswith('data\\') else icon
            icon_ok = 'local:' + str(os.path.exists(os.path.join(r'D:\MabinogiPotato\data', rel.replace('/', '\\'))))
        rebirth = os.path.exists(r'D:\MabinogiPotato\data\gfx\gui\pet\pet_rebirth_icon_%s.dds' % pid)
        print('%s | %s / %s | shape=%s pos=%s | mesh=%s' % (pid, zh, en, a(x, 'Type_shape'), a(x, 'position_index'), dm))
        print('      icon=%s (%s) | rebirth=%s | desc=%s' % (icon or '空', icon_ok, rebirth,
                                                             a(x, 'Init_Desc')[:36].encode('unicode_escape').decode()))


show([x for x in pets if a(x, 'Type_shape') == '0'], 'Type_shape=0 的条目')
show([x for x in pets if not a(x, 'Card_Icon').strip()], '卡图为空的条目')
