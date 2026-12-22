import re
for p in (r'D:\g22\_extract_g22srv_full\server\LoginServer64\LoginServer2.exe',
          r'D:\g22\_extract_g22srv_full\server\LoginServer64\StandardD64.dll'):
    data = open(p,'rb').read()
    hits = []
    for enc in ('utf-16-le',):
        s = data.decode('utf-16-le','ignore')
        for m in re.finditer(r'[ -~]{4,}', s):
            t = m.group(0)
            if 'age' in t.lower() and ('table' in t.lower() or '.data' in t.lower()):
                hits.append(t)
    print(p, '->')
    for h in sorted(set(hits))[:12]:
        print('   ', h)
