# -*- coding: utf-8 -*-
"""移除 itemdb.xml 中的 feature="gfXXX" 属性，消除特性解析弹窗"""
import os, re, shutil

p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\itemdb.xml'
bak = p + '.bak_features_20261126'
if not os.path.exists(bak):
    shutil.copyfile(p, bak)
    print('已备份 ->', bak)

raw = open(p, 'rb').read()
bom = raw[:3] == b'\xef\xbb\xbf'
t = raw[3:].decode('utf-8') if bom else raw.decode('utf-8')
n_before = len(re.findall(r'\s+feature="[^"]*"', t))
t2 = re.sub(r'\s+feature="[^"]*"', '', t)
n_left = len(re.findall(r'\s+feature="', t2))
print('移除 feature 属性:', n_before, '剩余:', n_left)

open(p, 'wb').write((b'\xef\xbb\xbf' if bom else b'') + t2.encode('utf-8'))
print('写回完成，大小', os.path.getsize(p))
