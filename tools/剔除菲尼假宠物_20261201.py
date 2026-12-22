# -*- coding: utf-8 -*-
"""从客户端宠物表里剔除「菲尼假宠物」（gfPetLeadingJob，Type_shape=0 且无卡图）。
输出：data\db\pet\PetRaceDesc.xml（UTF-16LE+BOM，其余字节原样），并留一份到 _tools 供发布。
"""
import os, re, shutil, hashlib

SRC = r'D:\g22\_tools\_extract\petracedesc.xml'
DST = r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
KEEP = r'D:\g22\_tools\_modified\PetRaceDesc_noFynni_20261201.xml'
BAK = r'D:\g22\_tools\_petrebirth_backup\v1224_dropfynni_20261201'

os.makedirs(os.path.dirname(KEEP), exist_ok=True)
os.makedirs(BAK, exist_ok=True)

raw = open(SRC, 'rb').read()
assert raw[:2] == b'\xff\xfe', '源文件不是 UTF-16LE BOM'
text = raw.decode('utf-16')

# 逐个 <Pet .../> 元素判断
pat = re.compile(r'[ \t]*<Pet\b[^>]*?/>[ \t]*\r?\n', re.S)
removed, kept = [], []


def attr(block, name):
    m = re.search(r'%s\s*=\s*"([^"]*)"' % name, block)
    return m.group(1) if m else ''


out = []
last = 0
for m in pat.finditer(text):
    blk = m.group(0)
    pid = attr(blk, 'ID')
    is_fynni = (attr(blk, 'Type_shape') == '0'
                and not attr(blk, 'Card_Icon').strip()
                and attr(blk, 'Init_Desc').startswith('gfPetLeadingJob'))
    out.append(text[last:m.start()])
    if is_fynni:
        removed.append(pid)
    else:
        out.append(blk)
        kept.append(pid)
    last = m.end()
out.append(text[last:])
new = ''.join(out)

print('原条目 %d，删除 %d，保留 %d' % (len(removed) + len(kept), len(removed), len(kept)))
print('删除 ID 区间: %s ~ %s' % (min(removed), max(removed)))
print('删除的 ID 是否连续:', sorted(map(int, removed)) == list(range(33000, 33102)))

open(KEEP, 'wb').write(new.encode('utf-16'))
shutil.copy2(KEEP, DST)
print('写出 %s (%d B)' % (KEEP, os.path.getsize(KEEP)))
print('已放置到客户端: %s (%d B)' % (DST, os.path.getsize(DST)))
print('回滚：删除该文件即恢复读包内原版')
