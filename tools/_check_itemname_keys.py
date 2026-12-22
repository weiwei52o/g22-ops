# -*- coding: utf-8 -*-
import re, io, os

CLIENT_DB = r'D:\G22_DIAG\_pack_db_itemdb.xml'      # 全量 87MB 导出
CLIENT_DB1 = r'D:\G22_DIAG\_pack1_db_itemdb.xml'
TXT = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'

ids = ['60010031','50100950','92394','92395','92396','93848','93849']

def read(p):
    with open(p,'rb') as f: d=f.read()
    if d[:2] in (b'\xff\xfe',): return d.decode('utf-16')
    try: return d.decode('utf-8')
    except: return d.decode('cp949','replace')

# 载入文本表
texts = {}
for line in io.open(TXT,'r',encoding='utf-8',errors='replace'):
    parts = line.rstrip('\n').split('\t')
    if len(parts) >= 2 and parts[0].strip().isdigit():
        texts[parts[0].strip()] = parts[1]

for path in [CLIENT_DB, CLIENT_DB1]:
    if not os.path.exists(path):
        print('缺文件', path); continue
    data = read(path)
    print('===', os.path.basename(path), len(data))
    for i in ids:
        m = re.search(r'<Mabi_Item\s+ID="%s"(.*?)/>' % i, data, re.S)
        if not m:
            print('  id', i, '未找到'); continue
        attrs = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
        n1 = attrs.get('Text_Name1','')
        d1 = attrs.get('Text_Desc1','')
        def keynum(s):
            mm = re.search(r'_LT\[xml\.itemdb\.(\d+)\]', s or '')
            return mm.group(1) if mm else None
        kn, kd = keynum(n1), keynum(d1)
        print('  id %s  Name1=%s(键 %s -> %r)  Desc1=%s(键 %s -> %r)' % (
            i, n1[:24], kn, texts.get(kn,'<缺失>')[:24], d1[:24], kd, texts.get(kd,'<缺失>')[:40]))
    break  # 只看全量包