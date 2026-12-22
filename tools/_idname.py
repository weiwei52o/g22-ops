# -*- coding: utf-8 -*-
import re
b = open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read()
t = b[3:].decode('utf-8', 'replace') if b[:3] == b'\xef\xbb\xbf' else b.decode('utf-8', 'replace')
for iid in ('60010031', '50100950'):
    m = re.search(r'<Mabi_Item ID="%s"[^>]*' % iid, t)
    if m:
        s = m.group(0)
        nm = re.search(r'Text_Name0="([^"]*)"', s)
        nm1 = re.search(r'Text_Name1="([^"]*)"', s)
        cat = re.search(r'Category="([^"]*)"', s)
        print(iid, '->', nm.group(1) if nm else '?', '/', nm1.group(1) if nm1 else '', '|', cat.group(1) if cat else '')
    else:
        print(iid, '-> 服务端 itemdb 无此 ID')
