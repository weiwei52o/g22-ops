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

srv_xml=r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml'
cli_xml=r'D:\g22\_tmp_clientdb\itemdb_client.xml'

t=load(srv_xml)
ids=set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',t))
print('服务端 itemdb.xml ID数 =', len(ids))

miss=[48050,48059,57653,57654,57655,57656,57697,57698,57699,57700,59787,59788,59789,59790,59791,59792,59793,59794,59795,59796,59797,59806,77841,83675,83676,83679,83680,83690,84475,84476,84487,84501,84544,84600,84615]
print('\n抽样 35 个在服务端XML里:')
for i in miss:
    print('  %-7d %s' % (i, '有' if i in ids else '缺失'))
