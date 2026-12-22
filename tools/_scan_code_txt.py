import os, re
base = r'D:\MabinogiPotato\data\local\code'
for f in ['client.china.txt', 'interface.china.txt', 'standard.china.txt', 'skill.china.txt']:
    p = os.path.join(base, f)
    b = open(p, 'rb').read()
    t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
    print('====', f, len(b), 'UTF16' if b[:2] == b'\xff\xfe' else 'UTF8', '行', t.count('\n'))
    for ln in t.split('\n'):
        low = ln.lower()
        if 'pet' in low or '200101' in ln or '490344' in ln:
            print('   ', repr(ln.strip()[:100]))
