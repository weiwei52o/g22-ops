import re
p=r'D:\g22\_extract_g22srv_full\server\DB_XMLServer\XMLDB.exe'
d=open(p,'rb').read()
s=d.decode('utf-16-le','ignore')
for t in dict.fromkeys(m.group(0) for m in re.finditer(r'[ -~]{4,}', s)):
    if any(k in t.lower() for k in ('launcher','config','.xml','port','arg','mode')):
        print(repr(t))
