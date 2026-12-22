import os
targets = ['金毛巡回犬', '黄色金多犬', '斑点狗', '灰狼', '白羊']
base = r'D:\MabinogiPotato\data\local\code'
for f in os.listdir(base):
    if not f.lower().endswith('.txt'): continue
    b = open(os.path.join(base, f), 'rb').read()
    t = b.decode('utf-16') if b[:2] == b'\xff\xfe' else b.decode('utf-8-sig', errors='ignore')
    hits = []
    for ln in t.split('\n'):
        if any(tg in ln for tg in targets):
            hits.append(ln.strip()[:90])
    if hits:
        print('==', f, len(hits))
        for h in hits[:5]: print('   ', repr(h))
print('done')
