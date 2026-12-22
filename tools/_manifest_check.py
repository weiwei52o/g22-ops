# -*- coding: utf-8 -*-
"""核对更新清单 files.txt 的每一行：服务器上文件是否存在、大小/sha 是否匹配。"""
import os, hashlib

MASTER = r'D:\g22\_newshop\server\_master'
WEB = r'D:\g22\_newshop\server\wwwroot\web'
CH = 'Launcher'
fp = os.path.join(MASTER, CH, 'files.txt')
lines = [l for l in open(fp, encoding='utf-8').read().splitlines() if l.strip()]
print('清单条目 %d 行, 文件 %d B' % (len(lines), os.path.getsize(fp)))

roots = [
    ('_master', MASTER),
    ('wwwroot', WEB),
]
bad = []
ok = 0
for ln in lines:
    parts = ln.split('|')
    if len(parts) < 3:
        bad.append((ln, '格式异常')); continue
    path, size, sha = parts[0], parts[1], parts[2].lower()
    found = None
    for tag, root in roots:
        p = os.path.join(root, path.replace('/', os.sep))
        if os.path.isfile(p):
            found = (tag, p); break
    if not found:
        bad.append((path, '两处都找不到文件')); continue
    tag, p = found
    sz = os.path.getsize(p)
    if str(sz) != size:
        bad.append((path, '大小不符 %s vs 实际 %d [%s]' % (size, sz, tag))); continue
    if path.lower().endswith('.pack'):
        h = hashlib.sha256(open(p, 'rb').read()).hexdigest()
    else:
        h = hashlib.sha256(open(p, 'rb').read()).hexdigest()
    if h != sha:
        bad.append((path, 'sha 不符 清单%s 实际%s [%s]' % (sha[:12], h[:12], tag))); continue
    ok += 1

print('\n通过 %d / %d' % (ok, len(lines)))
if bad:
    print('\n问题条目 %d 个:' % len(bad))
    for p, why in bad[:40]:
        print('  %-56s %s' % (p, why))
