# -*- coding: utf-8 -*-
r"""看 position_index 的分布，以及 1300~1400（伙伴区）里都坐着谁。"""
import re, collections

PET = r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
NAMES = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
RACE = r'D:\g22\_tools\_extract\client_race.xml'

t = open(PET, 'rb').read().decode('utf-16')
pets = re.findall(r'<Pet\b[^>]*?/>', t)


def a(s, n):
    m = re.search(n + r'\s*=\s*"([^"]*)"', s)
    return m.group(1) if m else ''


names = {}
for ln in open(NAMES, 'rb').read().decode('utf-16').replace('\r\n', '\n').split('\n'):
    if '\t' in ln:
        k, v = ln.split('\t', 1)
        names[k.strip()] = v.strip()

raw = open(RACE, 'rb').read()
txt = raw.decode('utf-16', 'ignore') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8', 'ignore')
en = {}
for m in re.finditer(r'<Race\b[^>]*>', txt):
    tag = m.group(0)
    rid = re.search(r'\bID\s*=\s*"(\d+)"', tag)
    if not rid:
        continue
    e = re.search(r'EnglishName\s*=\s*"([^"]*)"', tag)
    l = re.search(r'LocalName\s*=\s*"([^"]*)"', tag)
    key = ''
    if l:
        mm = re.match(r'_LT\[([^\]]+)\]', l.group(1))
        if mm:
            key = re.sub(r'^xml\.race\.', '', mm.group(1))
    en[rid.group(1)] = (names.get(key, ''), e.group(1) if e else '')


def label(pid):
    zh, e = en.get(pid, ('', ''))
    return '%s/%s' % (zh, e)


pos = collections.Counter(int(a(x, 'position_index')) for x in pets if a(x, 'position_index').isdigit())
print('position_index 共 %d 个不同值' % len(pos))
print('按数值排序（值:条数）：')
print('  ' + '  '.join('%d:%d' % (k, pos[k]) for k in sorted(pos)))

print('\n===== 1300~1400 区间（伙伴区）=====')
for x in pets:
    p = a(x, 'position_index')
    if p.isdigit() and 1300 <= int(p) <= 1400:
        pid = a(x, 'ID')
        print('%s | %s | pos=%s | shape=%s' % (pid, label(pid), p, a(x, 'Type_shape')))

print('\n===== 所有带 狐狸/Fox 的条目 =====')
for x in pets:
    pid = a(x, 'ID')
    lb = label(pid)
    if '狐狸' in lb or 'Fox' in lb or '狐' in lb:
        print('%s | %s | pos=%s | shape=%s' % (pid, lb, a(x, 'position_index'), a(x, 'Type_shape')))
