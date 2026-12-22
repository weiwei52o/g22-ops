# -*- coding: utf-8 -*-
"""静态体检：找出"只有个别脚本才用到的 API 调用"，用于定位官方脚本在本服不兼容的点。"""
import os, re, collections

DIRS = [r'D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item']
SUSPECT = {'item93848.mint','item92394.mint','item92395.mint','item92396.mint',
           'item50002010.mint','item50100040.mint','item92393.mint','item50100039.mint'}

def load(p):
    d = open(p, 'rb').read()
    if d[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return d.decode('utf-16', 'replace')
    try:
        return d.decode('cp949', 'replace')
    except Exception:
        return d.decode('utf-8', 'replace')

call = re.compile(r'\b([A-Za-z_][A-Za-z0-9_]*)\s*\(')
files = {}
for d in DIRS:
    for fn in os.listdir(d):
        if fn.lower().endswith('.mint'):
            files[fn] = load(os.path.join(d, fn))

# 统计每个 "标识符(" 出现在多少个文件里
where = collections.defaultdict(set)
for fn, t in files.items():
    for m in call.finditer(t):
        where[m.group(1)].add(fn)

print('脚本数', len(files))
print('\n=== 仅在 1~3 个脚本里出现的调用（可能是本服不支持的 API）===')
for name, fs in sorted(where.items(), key=lambda kv: len(kv[1])):
    if len(fs) <= 3 and name not in ('if','for','while','switch','return','sizeof','Random','case'):
        mark = ' <== 可疑文件' if fs & SUSPECT else ''
        print(f'  {name:38s} {len(fs)} 个文件 {sorted(fs)[:3]}{mark}')