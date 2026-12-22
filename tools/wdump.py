import re
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
d=open(p,'rb').read()
print('size',len(d))
# 宽字符串提取工具
def wstrings(seg, minlen=3):
    out=[]; i=0; cur=b''
    for ch in seg:
        pass
    # 简单做法: 正则匹配 utf-16le ascii/utf8 片段
    pats=re.findall(rb'(?:[\x20-\x7e]\x00){3,60}', seg)
    return [x.decode('utf-16-le') for x in pats]
i=d.find(b'unknown feature type')
seg=d[max(0,i-3000):i+3000]
for x in wstrings(seg): print('  ',x)
print('--- gf 名称统计 ---')
gfs=set(x for x in wstrings(d) if x.startswith('gf'))
print('count', len(gfs))
print(sorted(gfs)[:20])
