import os, re
d = r'D:\g22\_extract_g22srv_full\server\LoginServer64\data\db\Pet'
for f in os.listdir(d):
    if not f.lower().endswith('.xml') or '.fullbak' in f: continue
    p = os.path.join(d, f)
    raw = open(p, 'rb').read()
    try:
        t = raw[2:].decode('utf-16-le') if raw[:2] == b'\xff\xfe' else raw.decode('utf-8', 'ignore')
    except Exception:
        t = raw.decode('utf-8', 'ignore')
    print(f, os.path.getsize(p), '含490114:', t.count('490114'), '| 含490113:', t.count('490113'))
