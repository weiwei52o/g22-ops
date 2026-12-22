# -*- coding: utf-8 -*-
import re
def load(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b[2:].decode('utf-16-le','replace')
    for enc in ('utf-16','utf-8-sig','utf-8'):
        try:
            t=b.decode(enc)
            if '<' in t: return t
        except Exception: pass
    return b.decode('latin-1')
srv=load(r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml')
sids=set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',srv))
pack_txt=load(r'D:\g22\_origshop\_cmp\pack_ItemDB.china.txt')
pids=set()
for line in pack_txt.splitlines():
    i=line.find('\t')
    if i>0 and line[:i].strip().isdigit(): pids.add(int(line[:i].strip()))
raw=open(r'D:\g22\_origshop\_cmp\shop_classids.txt').read()
cls=[int(x) for x in re.findall(r'^\s*(\d+)\s*$',raw,re.M)]
cls=sorted(set(cls))
print('在售商品 classid 数 =',len(cls))
miss=[c for c in cls if c not in sids]
print('服务端 itemdb.xml 不认识的 =',len(miss))
print('  ',miss)
print('其中客户端 pack 表认识但服务端不认识的 =',len([c for c in miss if c in pids]))
print('  ',[c for c in miss if c in pids])
print('两边都不认识的（连客户端都没定义）=',len([c for c in miss if c not in pids]))
print('  ',[c for c in miss if c not in pids])
