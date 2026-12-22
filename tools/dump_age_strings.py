import re
p=r'D:\g22\_extract_g22srv_full\server\LoginServer64\LoginServer2.exe'
d=open(p,'rb').read()
s=d.decode('utf-16-le','ignore')
strs=[m.group(0) for m in re.finditer(r'[ -~]{5,}', s)]
# print strings mentioning data or age or table paths
for t in strs:
    lt=t.lower()
    if ('.data' in lt) or ('agetable' in lt) or ('age table' in lt) or ('features' in lt):
        print(repr(t))
