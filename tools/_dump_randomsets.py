# -*- coding: utf-8 -*-
import re, io
f = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml'
data = open(f, 'rb').read()
for enc in ('utf-8', 'utf-16', 'cp949'):
    try:
        txt = data.decode(enc)
        if '<Set' in txt:
            print('编码', enc); break
    except Exception:
        continue

ids = ['1744', '1745', '1746']
texts = {}
for line in io.open(r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt', 'r', encoding='utf-8', errors='replace'):
    p = line.rstrip('\n').split('\t')
    if len(p) >= 2:
        texts[p[0].strip()] = p[1]

for i in ids:
    m = re.search(r'<Set\s+id="%s"(.*?)</Set>' % i, txt, re.S)
    if not m:
        m = re.search(r'<Set\s+id="%s"[^>]*>(.*?)</Set>' % i, txt, re.S)
    if not m:
        print('set', i, '未找到'); continue
    body = m.group(1)
    items = re.findall(r'class="?(\d+)"?', body) or re.findall(r'item="?(\d+)"?', body)
    print('=== Set', i, '候选', len(items))
    print('   ', body.strip()[:400].replace('\n', ' '))