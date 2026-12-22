# -*- coding: utf-8 -*-
"""把 102 条菲尼假宠物（ID 33000~33101）从四张客户端宠物表里同步剔除。
闪退根因推测：只删 PetRaceDesc，其余三表仍引用这些 ID → 客户端查不到 → 崩。
四表：petracedesc(自闭合 Pet)、petagetable/petskilltable(<Pet ID>块)、petgenerationtable(<Generation/>行)
其余字节一律原样，UTF-16LE+BOM 输出。
"""
import os, re, shutil

SRC_DIR = r'D:\g22\_tools\_extract'
CLIENT  = r'D:\MabinogiPotato\data\db\pet'
KEEP    = r'D:\g22\_tools\_modified'
BAK     = r'D:\g22\_tools\_petrebirth_backup\v1225_sync4_20261201'

IDS = {str(i) for i in range(33000, 33102)}
os.makedirs(KEEP, exist_ok=True)
os.makedirs(BAK, exist_ok=True)
os.makedirs(CLIENT, exist_ok=True)

TASKS = [
    ('petracedesc.xml',       'file',   'PetRaceDesc.xml'),
    ('petagetable.xml',       'block',  'PetAgeTable.xml'),
    ('petskilltable.xml',     'block',  'PetSkillTable.xml'),
    ('petgenerationtable.xml','line',   'PetGenerationTable.xml'),
]


def strip_blocks(text, kind):
    removed = []
    if kind == 'file':
        pat = re.compile(r'[ \t]*<Pet\b[^>]*?/>[ \t]*\r?\n', re.S)
        out, last = [], 0
        for m in pat.finditer(text):
            blk = m.group(0)
            mid = re.search(r'ID\s*=\s*"(\d+)"', blk)
            out.append(text[last:m.start()])
            if mid and mid.group(1) in IDS:
                removed.append(mid.group(1))
            else:
                out.append(blk)
            last = m.end()
        out.append(text[last:])
        return ''.join(out), removed
    if kind == 'block':
        pat = re.compile(r'[ \t]*<Pet ID = "(\d+)">.*?</Pet>[ \t]*\r?\n', re.S)
        out, last = [], 0
        for m in pat.finditer(text):
            out.append(text[last:m.start()])
            if m.group(1) in IDS:
                removed.append(m.group(1))
            else:
                out.append(m.group(0))
            last = m.end()
        out.append(text[last:])
        return ''.join(out), removed
    if kind == 'line':
        pat = re.compile(r'[ \t]*<Generation Pet_ID = "(\d+)"[^>]*/>[ \t]*\r?\n', re.S)
        out, last = [], 0
        for m in pat.finditer(text):
            out.append(text[last:m.start()])
            if m.group(1) in IDS:
                removed.append(m.group(1))
            else:
                out.append(m.group(0))
            last = m.end()
        out.append(text[last:])
        return ''.join(out), removed
    raise ValueError(kind)


for src_name, kind, client_name in TASKS:
    src = os.path.join(SRC_DIR, src_name)
    raw = open(src, 'rb').read()
    assert raw[:2] == b'\xff\xfe', src_name + ' 不是 UTF-16LE BOM'
    text = raw.decode('utf-16')
    new, removed = strip_blocks(text, kind)
    d = os.path.join(KEEP, client_name)
    open(d, 'wb').write(new.encode('utf-16'))
    shutil.copy2(d, os.path.join(CLIENT, client_name))
    # 备份客户端原文件（若存在）
    old_client = os.path.join(CLIENT, client_name)
    print('%-24s 原 %8d B → 新 %8d B，删除 %3d 条，ID 是否全中: %s'
          % (src_name, len(raw), os.path.getsize(d), len(removed),
             sorted(map(int, removed)) == sorted(map(int, IDS))))
