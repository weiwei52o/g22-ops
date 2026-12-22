# -*- coding: utf-8 -*-
import io
p1=r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml'
b=open(p1,'rb').read(4000)
print('itemdb.xml 前16字节:', b[:16])
for enc in ('utf-16','utf-8-sig','gbk'):
    try:
        t=b.decode(enc)
        print('try',enc,'OK ->', repr(t[:120]))
    except Exception as e:
        print('try',enc,'FAIL',e)
print('---- 全文找 Mabi_Item ----')
raw=open(p1,'rb').read()
for enc in ('utf-16','utf-8-sig','gbk','latin-1'):
    try:
        s=raw.decode(enc)
    except Exception:
        continue
    i=s.find('<Mabi_Item')
    print(enc,'idx',i)
    if i>=0:
        print(repr(s[i:i+700]))
        break
print()
print('==== ItemDB.china.txt 前 500 字符 ====')
p2=r'D:\g22\server_yd\server\GameServer64_ch1\data\local\xml\ItemDB.china.txt'
r2=open(p2,'rb').read(600)
print(r2[:16])
for enc in ('utf-16','utf-8-sig','gbk'):
    try:
        print(enc,'->',repr(r2.decode(enc,'replace')[:400]))
    except Exception as e:
        print(enc,'FAIL',e)
