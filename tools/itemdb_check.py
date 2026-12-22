p = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\itemdb.xml'
raw = open(p,'rb').read()
t = raw.decode('utf-8', 'ignore')
import re
for pid in ('490114','490113'):
    idxs = [m.start() for m in re.finditer(pid, t)]
    print(pid, '出现', len(idxs), '次')
    for i in idxs[:4]:
        s = t.rfind('<Item', 0, i)
        e = t.find('</Item>', i)
        seg = t[s:e+7]
        if len(seg) < 400: print('   ', seg.replace('\n',''))
