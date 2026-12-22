import re
p=r'D:\g22\_extract_g22srv_full\server\LoginServer64\LoginServer2.exe'
d=open(p,'rb').read()
s=d.decode('utf-16-le','ignore')
for t in dict.fromkeys(m.group(0) for m in re.finditer(r'[ -~]{4,}', s)):
    lt=t.lower()
    if any(k in lt for k in ('database','serverinfo','13001','address','connect to','xml')):
        print(repr(t))
