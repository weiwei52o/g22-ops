# -*- coding: utf-8 -*-
"""生成修正后的两处 XML：原件恢复可见 + 删除 frame 里的装饰副本"""
import os, re, io

DUMP = r'D:\g22\_tools\_acf_dump'
OUT = r'D:\g22\_tools\_fix_preview_1206'
os.makedirs(OUT, exist_ok=True)

def load(p):
    raw = open(p, 'rb').read()
    bom = raw[:2] == b'\xff\xfe'
    t = raw.decode('utf-16') if bom else raw.decode('utf-8-sig')
    return t, bom

def save(p, t, bom):
    if bom:
        open(p, 'wb').write(b'\xff\xfe' + t.encode('utf-16-le'))
    else:
        open(p, 'wb').write(b'\xef\xbb\xbf' + t.encode('utf-8'))

# ---------- 1) newcharacter2renewal.xml ----------
src1 = os.path.join(DUMP, 'db_layout2_newcharacter_renewal_newcharacter2renewal.xml')
t, bom = load(src1)
print('newcharacter2renewal: bom=%s, len=%d, CRLF=%s' % (bom, len(t), '\r\n' in t))

pairs = [
 ('<Text __locale="!USA" name="PreviewTitle" title="_LT[xml.layout.1440]" x="1000" y="1000" width="1" height="1" visible="false" __feature="gfTutorialRenewal2014" />',
  '<Text __locale="!USA" name="PreviewTitle" title="_LT[xml.layout.1440]" x="288" y="355" width="120" height="25" __feature="gfTutorialRenewal2014" />'),
 ('<Frame __locale="!USA & !japan" name="PreviewFrame" x="1000" y="1000" width="1" height="1" visible="false" __feature="gfTutorialRenewal2014">',
  '<Frame __locale="!USA & !japan" name="PreviewFrame" x="284" y="359" width="115" height="80" __feature="gfTutorialRenewal2014">'),
 ('<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="10" width="115" height="20" />'),
 ('<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="30" width="115" height="20" />'),
 ('<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="50" width="115" height="20" />'),
]
for old, new in pairs:
    assert old in t, '未命中: ' + old[:60]
    t = t.replace(old, new, 1)
out1 = os.path.join(OUT, 'newcharacter2renewal.xml')
save(out1, t, bom)
print('  写出 %s  %d B（原 %d B）' % (out1, os.path.getsize(out1), os.path.getsize(src1)))

# ---------- 2) appearancechangeframe.xml ----------
src2 = os.path.join(DUMP, 'db_layout2_equipmentcollection_firstlayer_secondlayer_appearancechangeframe.xml.xml')
t2, bom2 = load(src2)
print('appearancechangeframe: bom=%s, len=%d' % (bom2, len(t2)))
lines = t2.split('\r\n') if '\r\n' in t2 else t2.split('\n')
keep = []
removed = 0
for l in lines:
    s = l.strip()
    if s.startswith('<Text name="PreviewTitle"') or s.startswith('<CheckBox name="PreviewButton'):
        removed += 1
        continue
    if s.startswith('<!-- 试穿选项'):
        removed += 1
        continue
    keep.append(l)
t2b = '\r\n'.join(keep) if '\r\n' in t2 else '\n'.join(keep)
out2 = os.path.join(OUT, 'appearancechangeframe.xml')
save(out2, t2b, bom2)
print('  删除 %d 行，写出 %s  %d B（原 %d B）' % (removed, out2, os.path.getsize(out2), os.path.getsize(src2)))
print('  残留 Preview 次数:', t2b.count('Preview'))
