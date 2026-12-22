# -*- coding: utf-8 -*-
r"""在 1.2.26 已剔除菲尼宠物表的基础上，再删掉 10 条伙伴（730201~730210）。
四张表同步删（外形/年龄/技能/世代），其余字节原样，UTF-16LE+BOM。
"""
import os, re, shutil

CLIENT = r'D:\MabinogiPotato\data\db\pet'
KEEP   = r'D:\g22\_tools\_modified'
BAK    = r'D:\g22\_tools\_petrebirth_backup\v1227_droppartner_20261201'

IDS = {str(i) for i in range(730201, 730211)}
os.makedirs(KEEP, exist_ok=True)
os.makedirs(BAK, exist_ok=True)

TASKS = [('PetRaceDesc.xml', 'file'),
         ('PetAgeTable.xml', 'block'),
         ('PetSkillTable.xml', 'block'),
         ('PetGenerationTable.xml', 'line')]


def strip(text, kind):
    removed = []
    if kind == 'file':
        pat = re.compile(r'[ \t]*<Pet\b[^>]*?/>[ \t]*\r?\n', re.S)
    elif kind == 'block':
        pat = re.compile(r'[ \t]*<Pet ID = "(\d+)">.*?</Pet>[ \t]*\r?\n', re.S)
    else:
        pat = re.compile(r'[ \t]*<Generation Pet_ID = "(\d+)"[^>]*/>[ \t]*\r?\n', re.S)
    out, last = [], 0
    for m in pat.finditer(text):
        blk = m.group(0)
        mid = m.group(1) if m.groups() else None
        if mid is None:
            mm = re.search(r'ID\s*=\s*"(\d+)"', blk)
            mid = mm.group(1) if mm else ''
        out.append(text[last:m.start()])
        if mid in IDS:
            removed.append(mid)
        else:
            out.append(blk)
        last = m.end()
    out.append(text[last:])
    return ''.join(out), removed


for name, kind in TASKS:
    path = os.path.join(CLIENT, name)
    raw = open(path, 'rb').read()
    assert raw[:2] == b'\xff\xfe', name + ' 不是 UTF-16LE BOM'
    text = raw.decode('utf-16')
    new, removed = strip(text, kind)
    shutil.copy2(path, os.path.join(BAK, name))
    d = os.path.join(KEEP, name)
    open(d, 'wb').write(new.encode('utf-16'))
    shutil.copy2(d, path)
    print('%-24s %8d B → %8d B，删 %2d 条，删全了吗: %s'
          % (name, len(raw), os.path.getsize(d), len(removed),
             sorted(map(int, removed)) == sorted(map(int, IDS))))
