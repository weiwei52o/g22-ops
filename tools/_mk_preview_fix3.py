# -*- coding: utf-8 -*-
"""v3: 试穿块改到窗口内安全坐标（色板下方 27px、右边缘贴窗口）"""
import os
SRC = r'D:\g22\_tools\_acf_dump\db_layout2_newcharacter_renewal_newcharacter2renewal.xml'
OUT = r'D:\g22\_tools\_fix_preview_1206\newcharacter2renewal_v3.xml'
t = open(SRC, 'rb').read().decode('utf-16')

pairs = [
 ('<Text __locale="!USA" name="PreviewTitle" title="_LT[xml.layout.1440]" x="1000" y="1000" width="1" height="1" visible="false" __feature="gfTutorialRenewal2014" />',
  '<Text __locale="!USA" name="PreviewTitle" title="_LT[xml.layout.1440]" x="185" y="282" width="105" height="25" __feature="gfTutorialRenewal2014" />'),
 ('<Frame __locale="!USA & !japan" name="PreviewFrame" x="1000" y="1000" width="1" height="1" visible="false" __feature="gfTutorialRenewal2014">',
  '<Frame __locale="!USA & !japan" name="PreviewFrame" x="181" y="306" width="105" height="80" __feature="gfTutorialRenewal2014">'),
 ('<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="10" width="105" height="20" />'),
 ('<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="30" width="105" height="20" />'),
 ('<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="50" width="105" height="20" />'),
]
for old, new in pairs:
    assert old in t, '未命中: ' + old[:70]
    t = t.replace(old, new, 1)

open(OUT, 'wb').write(b'\xff\xfe' + t.encode('utf-16-le'))
print('写出', OUT, os.path.getsize(OUT), 'B')
for l in t.replace('\r\n', '\n').split('\n'):
    if 'Preview' in l and '!USA' in l or 'name="PreviewButton' in l:
        print('   ', l.strip()[:150])
