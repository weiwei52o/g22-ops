# -*- coding: utf-8 -*-
import re
d = open(r'D:\G22_DIAG\_pack_db_itemdb.xml', 'rb').read().decode('utf-8', 'replace')
for i in ['50002010', '50100040', '92393', '50100039']:
    m = re.search(r'<Mabi_Item\s+ID="' + i + r'"(.*?)/>', d, re.S)
    if m:
        a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
        print(i, 'OK  Name0=', a.get('Text_Name0', '')[:40], ' Name1=', a.get('Text_Name1', '')[:40])
    else:
        print(i, '客户端 itemdb 里没有')