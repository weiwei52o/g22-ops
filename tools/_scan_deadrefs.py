import os, re

SC = r'D:\g22\_newshop\server\GameServer64_ch1\data\script'
DATA = r'D:\g22\_newshop\server\GameServer64_ch1\data'

# 建立大小写不敏感的文件索引
index = set()
for dp, _, fs in os.walk(DATA):
    for fn in fs:
        index.add(os.path.relpath(os.path.join(dp, fn), DATA).replace('\\', '/').lower())

pat = re.compile(r'`([^`]*?\.mint)`')
miss = []
for dp, _, fs in os.walk(SC):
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
            s = line.strip()
            if s.startswith('//'): continue
            for m in pat.finditer(line):
                ref = m.group(1).replace('\\', '/')
                # 三种解析方式
                cands = []
                if ref.startswith('data/'):
                    cands.append(ref[5:])
                    cands.append(os.path.relpath(os.path.join(dp, ref), DATA).replace('\\', '/'))
                else:
                    cands.append(os.path.relpath(os.path.join(dp, ref), DATA).replace('\\', '/'))
                    cands.append('script/' + ref)
                if not any(c.lower() in index for c in cands):
                    miss.append((os.path.relpath(p, SC), ln, ref, s[:110]))

print('引用但文件不存在的 .mint:', len(miss))
for x in miss:
    print('  %-38s :%-5d -> %-46s | %s' % x)