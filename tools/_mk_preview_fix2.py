# -*- coding: utf-8 -*-
"""v2: 原件恢复坐标与可见，并去掉 __feature 门控（保证控件一定被创建）"""
import os
SRC = r'D:\g22\_tools\_acf_dump\db_layout2_newcharacter_renewal_newcharacter2renewal.xml'
OUT = r'D:\g22\_tools\_fix_preview_1206\newcharacter2renewal_v2.xml'
t = open(SRC, 'rb').read().decode('utf-16')

pairs = [
 ('<Text __locale="!USA" name="PreviewTitle" title="_LT[xml.layout.1440]" x="1000" y="1000" width="1" height="1" visible="false" __feature="gfTutorialRenewal2014" />',
  '<Text __locale="!USA" name="PreviewTitle" title="_LT[xml.layout.1440]" x="288" y="355" width="120" height="25" />'),
 ('<Frame __locale="!USA & !japan" name="PreviewFrame" x="1000" y="1000" width="1" height="1" visible="false" __feature="gfTutorialRenewal2014">',
  '<Frame __locale="!USA & !japan" name="PreviewFrame" x="284" y="359" width="115" height="80">'),
 ('<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="10" width="115" height="20" />'),
 ('<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="30" width="115" height="20" />'),
 ('<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="0" width="1" height="1" />',
  '<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="50" width="115" height="20" />'),
]
for old, new in pairs:
    assert old in t, '未命中: ' + old[:70]
    t = t.replace(old, new, 1)
assert t.count('gfTutorialRenewal2014') == 2, '应只剩 japan 两条, 实际=%d' % t.count('gfTutorialRenewal2014')
open(OUT, 'wb').write(b'\xff\xfe' + t.encode('utf-16-le'))
print('写出', OUT, os.path.getsize(OUT), 'B')
