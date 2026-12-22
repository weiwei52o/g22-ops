import re,os,glob
pat=re.compile(rb'feature\s*=\s*"([^"]*)"')
from collections import Counter
def scan(path,limit=2000000):
    c=Counter(); n=0
    with open(path,'rb') as f:
        data=f.read()
    for m in pat.finditer(data):
        v=m.group(1)
        key = v if len(v)<20 else v[:10]+b'...'
        c[key]+=1; n+=1
    return n, c
files=[]
for root in [r'D:\g22\server_yd\server\LoginServer64\data', r'D:\g22\server_yd\server\GameServer64_ch1\data\db']:
    for dp,dn,fn in os.walk(root):
        for f in fn:
            if f.lower().endswith('.xml'):
                files.append(os.path.join(dp,f))
print('files', len(files))
tot=Counter(); hit=0
for p in files[:60]:
    try:
        n,c=scan(p)
    except Exception: continue
    if n:
        hit+=1
        print(os.path.basename(p), n, list(c.items())[:6])
        tot.update(c)
# itemdb 单独
p=r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml'
n,c=scan(p)
print('itemdb feature refs', n)
print('distinct sample', [ (k, v) for k,v in c.most_common(20)])
