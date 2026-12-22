import os, re
sc = r'D:\g22\_newshop\server\GameServer64_ch1\data\script'
for dp, _, fs in os.walk(sc):
    for fn in fs:
        if not fn.endswith('.mint'): continue
        p = os.path.join(dp, fn)
        raw = open(p, 'rb').read()
        t = None
        for e in ('utf-16', 'utf-8-sig', 'cp949'):
            try: t = raw.decode(e); break
            except Exception: pass
        if not t: continue
        for ln, line in enumerate(t.split('\n'), 1):
            if 'comDamage.mint' not in line: continue
            if 'data/script/dungeon2/comDamage.mint' in line: continue
            print(os.path.relpath(p, sc), ln, line.strip()[:160])