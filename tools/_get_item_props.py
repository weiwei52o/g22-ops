# -*- coding: utf-8 -*-
import re, io
f = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
ids = ['60010031','50100950','92394','92395','92396','93848','93849']
want = set(ids)
data = io.open(f, 'r', encoding='utf-8', errors='replace').read()
print('chars', len(data))
found = set()
for m in re.finditer(r'<Mabi_Item\s+ID="(\d+)"(.*?)/>', data, re.S):
    i = m.group(1)
    if i in want:
        found.add(i)
        attrs = dict(re.findall(r'(\w+)="([^"]*)"', m.group(2)))
        keep = ['ID','Text_Name0','Bundle_Type','Bundle_Max','Price_Buy','Price_Sell','Attr_Type',
                'File_InvImage','Inv_XSize','Inv_YSize','Category','Expiration','Attr_ActionFlag']
        print('---', i)
        for k in keep:
            if k in attrs: print('   ', k, '=', attrs[k])
print('missing:', want - found)
