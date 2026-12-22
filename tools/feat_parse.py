p=r'D:\g22\server_yd\server\LoginServer64\data\features.xml.compiled'
d=open(p,'rb').read()
def u16(o): return d[o] | (d[o+1]<<8)
# 尝试: 头部 2 字节 = 记录数? 刚才 0x1B=27，不对，先按 "len,name,type" 逐条解析，忽略头部
o=2
recs=[]
try:
    while o < len(d):
        ln=u16(o); o+=2
        nm=d[o:o+ln]; o+=ln
        tp=u16(o); o+=2
        recs.append((nm, tp))
except Exception as e:
    print('parse stop at', o, e)
print('records', len(recs), 'consumed', o, 'total', len(d))
print('first 5', [(r[0][:20], r[1]) for r in recs[:5]])
types=[r[1] for r in recs]
print('type min/max', min(types), max(types), 'distinct', len(set(types)))
from collections import Counter
c=Counter(types)
print('types>=330 count', sum(1 for t in types if t>=330), 'distinct>=330', len(set(t for t in types if t>=330)))
print('sample high types', sorted(set(t for t in types if t>=330))[:30])
