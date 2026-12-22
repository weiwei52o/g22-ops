# -*- coding: utf-8 -*-
import re, io
DB = r'D:\G22_DIAG\_pack1_db_itemdb.xml'
TXT = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'

texts = {}
for line in io.open(TXT, 'r', encoding='utf-8', errors='replace'):
    p = line.rstrip('\n').split('\t')
    if len(p) >= 2:
        texts[p[0].strip()] = p[1]

d = open(DB, 'rb').read().decode('utf-8', 'replace')
for i in ['50002010', '50100040', '92393', '50100039']:
    m = re.search(r'<Mabi_Item\s+ID="' + i + r'"(.*?)/>', d, re.S)
    if not m:
        print(i, '未找到'); continue
    a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
    def kn(s):
        mm = re.search(r'_LT\[xml\.itemdb\.([\w]+)\]', s or '')
        return mm.group(1) if mm else None
    n1, d1 = a.get('Text_Name1', ''), a.get('Text_Desc1', '')
    print('---', i)
    print('   名称键', kn(n1), '=>', repr(texts.get(kn(n1), '<缺失>'))[:80])
    print('   说明键', kn(d1), '=>', repr(texts.get(kn(d1), '<缺失>'))[:110])
    print('   Name0', a.get('Text_Name0', '')[:40], '| Bundle_Max', a.get('Bundle_Max'), '| Category', a.get('Category', '')[:60])