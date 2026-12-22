# -*- coding: utf-8 -*-
import re, io

SETF = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml'
SRVDB = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
TXT  = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'

texts = {}
for line in io.open(TXT, 'r', encoding='utf-8', errors='replace'):
    p = line.rstrip('\n').split('\t')
    if len(p) >= 2:
        texts[p[0].strip()] = p[1]

db = io.open(SRVDB, 'r', encoding='utf-8', errors='replace').read()
name_key = {}
for m in re.finditer(r'<Mabi_Item\s+ID="(\d+)"(.*?)/>', db, re.S):
    a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(2)))
    n1 = a.get('Text_Name1', '')
    mm = re.search(r'_LT\[xml\.itemdb\.([\w]+)\]', n1)
    name_key[m.group(1)] = (mm.group(1) if mm else None, a.get('Text_Name0', ''))

def name_of(cid):
    k, n0 = name_key.get(cid, (None, ''))
    if k and k in texts:
        return texts[k]
    if k:
        return '[键%s未译]' % k
    return n0 or '[无定义]'

sdata = open(SETF, 'rb').read().decode('utf-16', 'replace')
for sid in ('1744', '1745', '1746'):
    m = re.search(r'<Set\s+id="%s"[^>]*>(.*?)</Set>' % sid, sdata, re.S)
    items = re.findall(r'<Item Rate="(\d+)" Arguments="([^"]*)"', m.group(1))
    tot = sum(int(r) for r, _ in items)
    print('=== Set %s  共 %d 项  权重合计 %d' % (sid, len(items), tot))
    shown = 0
    for rate, args in items:
        cid = re.search(r'id:(\d+)', args).group(1)
        print('   %-4s  %-7s %s' % (rate, cid, name_of(cid)))
        shown += 1
        if shown >= 18: break
    print()