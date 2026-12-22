# -*- coding: utf-8 -*-
import re, io

PATH = r'D:\G22_DIAG\_pack470_itemdb.xml'
TXT  = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'
ids = ['60010031','50100950','92394','92395','92396','93848','93849']

texts = {}
for line in io.open(TXT, 'r', encoding='utf-8', errors='replace'):
    p = line.rstrip('\n').split('\t')
    if len(p) >= 2 and p[0].strip().isdigit():
        texts[p[0].strip()] = p[1]

data = open(PATH, 'rb').read().decode('utf-8', 'replace')
print('chars', len(data))
for i in ids:
    m = re.search(r'<Mabi_Item\s+ID="%s"(.*?)/>' % i, data, re.S)
    if not m:
        print(i, '未找到'); continue
    attrs = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
    def kn(s):
        mm = re.search(r'_LT\[xml\.itemdb\.([\w]+)\]', s or '')
        return mm.group(1) if mm else None
    n1, d1 = attrs.get('Text_Name1',''), attrs.get('Text_Desc1','')
    print('--- id', i)
    print('    Name1', n1, '=> 键', kn(n1), '=>', repr(texts.get(kn(n1), '<缺失>')))
    print('    Desc1', d1, '=> 键', kn(d1), '=>', repr(texts.get(kn(d1), '<缺失>')))
    for extra in ('Text_Desc2','Text_Desc3','Text_Desc4','XML'):
        if extra in attrs:
            print('   ', extra, attrs[extra][:80])