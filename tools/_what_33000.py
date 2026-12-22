import re,os
from collections import Counter
raw=open(r'D:\g22\_tools\_pk_petracedesc.xml','rb').read().decode('utf-16')
ids=re.findall(r'<Pet\s+ID\s*=\s*"([0-9]+)"(.*?)(?=/>|>)', raw, re.S)
print('条目', len(ids))
shell=[(i,a) for i,a in ids if 33000<=int(i)<=33101]
print('空壳数', len(shell))
print('AI', Counter(re.search(r'AI_Normal = "([^"]*)"',a).group(1) if re.search(r'AI_Normal = "([^"]*)"',a) else '?' for i,a in shell).most_common(5))
print('Desc', Counter(re.search(r'Init_Desc = "([^"]*)"',a).group(1) if re.search(r'Init_Desc = "([^"]*)"',a) else '?' for i,a in shell).most_common(4))
print('LimitTime', Counter(re.search(r'LimitTime = "([^"]*)"',a).group(1) if re.search(r'LimitTime = "([^"]*)"',a) else '?' for i,a in shell).most_common(5))
print('样例:', shell[0][0], shell[0][1][:400])
print()
for root,dirs,files in os.walk(r'D:\MabinogiPotato\data\db'):
    for f in files:
        low=f.lower()
        if any(k in low for k in ('transform','awakening','rebirth','metamorph')):
            print('候选表', os.path.join(root,f))
