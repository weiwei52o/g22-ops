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
t=load(r'D:\g22\_tmp_clientdb\itemdb_client.xml')
ids=set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',t))
print('客户端 itemdb_client.xml ID数 =', len(ids))
srv=load(r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml')
sids=set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',srv))
print('服务端 itemdb.xml ID数 =', len(sids))
print('客户端有服务端没有 =', len(ids-sids))
print('服务端有客户端没有 =', len(sids-ids))
miss=[48050,57653,57697,59787,59790,59793,59806,77841,83675,83679,83690,84475,84487,84501,84544,84600,84615]
print('\n抽样在客户端XML里:')
for i in miss:
    print('  %-7d %s' % (i, '有' if i in ids else '缺失'))
