import re,os
from collections import Counter
root=r'D:\g22\server_yd\server\LoginServer64\data'
pat=re.compile(rb'(\w*[Ff]eature\w*)\s*=\s*"([^"]*)"')
c=Counter(); files=Counter()
for dp,dn,fn in os.walk(root):
    for f in fn:
        p=os.path.join(dp,f)
        try:
            if os.path.getsize(p)>100_000_000: continue
            d=open(p,'rb').read()
        except Exception: continue
        for m in pat.finditer(d):
            c[(m.group(1), m.group(2)[:24])]+=1
            files[f]+=1
print('attr variants:')
for k,v in c.most_common(30): print('  ',k,v)
print('files:', files.most_common(10))
