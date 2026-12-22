import re
for p in (r'D:\g22\_extract_g22srv_full\server\DB_XMLServer\XMLDB3.dll', r'D:\g22\_extract_g22srv_full\server\DB_XMLServer\XMLDB.exe'):
    d=open(p,'rb').read()
    s=d.decode('utf-16-le','ignore')
    print('###',p)
    for t in dict.fromkeys(m.group(0) for m in re.finditer(r'[ -~]{3,}', s)):
        lt=t.lower()
        if any(k in lt for k in ('launcher','accept','listen','connect','port','13001','socket')):
            print('  ',repr(t))
