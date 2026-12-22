# -*- coding: utf-8 -*-
"""对比指定礼包脚本：线上 vs 官方原版（949 解码后做行级差异摘要）。"""
import os, difflib, sys

OFF = r'D:\g22\_origshop\small\礼包'
LIVE = r'D:\g22\_newshop\server\GameServer64_ch1\data\script\Event\Item'

def find_off(fn):
    for root, _, files in os.walk(OFF):
        for f in files:
            if f.lower() == fn.lower():
                return os.path.join(root, f)
    return None

def rd(p):
    return open(p, 'rb').read().decode('cp949', 'replace').splitlines()

ids = sys.argv[1:] or ['item92394.mint','item92395.mint','item92396.mint','item60010031.mint','item50100950.mint','item50002010.mint','item50100040.mint']
for fn in ids:
    o = find_off(fn); l = os.path.join(LIVE, fn)
    if not o or not os.path.exists(l):
        print('skip', fn); continue
    a, b = rd(o), rd(l)
    print('\n' + '='*70)
    print(f'{fn}  官方 {len(a)} 行 / 线上 {len(b)} 行')
    # 只看增删的非注释、非空行
    d = list(difflib.unified_diff(a, b, lineterm='', n=0))
    keep = [x for x in d if x[:1] in '+-' and not x.startswith(('+++','---'))]
    keep = [x for x in keep if x[1:].strip() and not x[1:].strip().startswith('//')]
    if not keep:
        keep = ['(仅注释/空行差异)']
    for x in keep[:40]:
        print('  ', x.strip()[:160])