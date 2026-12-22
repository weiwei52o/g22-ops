# -*- coding: utf-8 -*-
r"""同步删除 petpartnertieup.xml 中 Race 指向已删伙伴（730203/730206~730210）的 6 行。
这张表是"伙伴"页签的数据源，不同步删会指向不存在的 race。
"""
import os, re, shutil

SRC = r'D:\g22\_tools\_extract\petpartnertieup.xml'
CLIENT = r'D:\MabinogiPotato\data\db\petpartnertieup.xml'
KEEP = r'D:\g22\_tools\_modified\petpartnertieup_nopartner_20261201.xml'
BAK = r'D:\g22\_tools\_petrebirth_backup\v1227_droppartner_20261201\petpartnertieup.xml.bak'

GONE = {'730203', '730206', '730207', '730208', '730209', '730210'}

raw = open(SRC, 'rb').read()
text = raw.decode('utf-16')
pat = re.compile(r'[ \t]*<PartnerCharacter\b[^>]*?/>[ \t]*\r?\n', re.S)
out, last, removed = [], 0, []
for m in pat.finditer(text):
    blk = m.group(0)
    race = re.search(r'Race="(\d+)"', blk)
    out.append(text[last:m.start()])
    if race and race.group(1) in GONE:
        removed.append(race.group(1))
    else:
        out.append(blk)
    last = m.end()
out.append(text[last:])
new = ''.join(out)
data = new.encode('utf-16')

os.makedirs(os.path.dirname(KEEP), exist_ok=True)
os.makedirs(os.path.dirname(BAK), exist_ok=True)
open(KEEP, 'wb').write(data)
if not os.path.exists(BAK):
    shutil.copy2(SRC, BAK)
shutil.copy2(KEEP, CLIENT)
print('删除 %d 行: %s' % (len(removed), removed))
print('剩余行数: %d' % new.count('<PartnerCharacter'))
print('%s (%d B) → 已放置 %s' % (KEEP, len(data), CLIENT))
