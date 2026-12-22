# -*- coding: utf-8 -*-
import re
for path in (r'D:\G22_DIAG\_pack470_itemdb.xml',):
    d = open(path, 'rb').read().decode('utf-8', 'replace')
    print('==', path, len(d))
    for i in ['50002010', '50100040', '92393', '50100039']:
        m = re.search(r'<Mabi_Item\s+ID="' + i + r'"(.*?)/>', d, re.S)
        if m:
            a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
            print('  ', i, 'OK Name0=', a.get('Text_Name0', '')[:50], 'Name1=', a.get('Text_Name1', '')[:40])
        else:
            print('  ', i, '缺失')