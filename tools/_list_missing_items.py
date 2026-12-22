# -*- coding: utf-8 -*-
import io
def load(p):
    b=open(p,'rb').read()
    if b[:2]==b'\xff\xfe': return b[2:].decode('utf-16-le','replace')
    for enc in ('utf-16','utf-8-sig','utf-8','cp949','gbk'):
        try:
            t=b.decode(enc)
            if '\t' in t: return t
        except Exception: pass
    return b.decode('latin-1')

pack=load(r'D:\g22\_origshop\_cmp\pack_ItemDB.china.txt')
srv=load(r'D:\g22\server_yd\server\GameServer64_ch1\data\local\xml\ItemDB.china.txt')

def rows(t):
    d={}
    for line in t.splitlines():
        i=line.find('\t')
        if i>0 and line[:i].strip().isdigit():
            d[int(line[:i].strip())]=line
    return d

P=rows(pack); S=rows(srv)
missing=sorted(set(P)-set(S))
print('缺失条目 %d 个' % len(missing))
for i in missing:
    f=P[i].split('\t')
    # 字段：ID, 名称... 打印前 6 个字段
    print('  %-8s %s' % (f[0], ' | '.join(x[:26] for x in f[1:7])))
