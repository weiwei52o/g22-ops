# -*- coding: utf-8 -*-
"""
布罗妮回忆录 BBU 任务经验按倍率压缩（只改 gainexp(次数, 单次经验) 的第二个数）

用法：python apply_bbu_rate.py 0.1 apply
"""
import re, os, sys, shutil

RATE = float(sys.argv[1]) if len(sys.argv) > 1 else 0.1
APPLY = len(sys.argv) > 2 and sys.argv[2].lower() == 'apply'

DIRS = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\db\GameQuest\C1_BBU',
    r'D:\g22\_newshop\server\GameServer64_house\data\db\GameQuest\C1_BBU',
]
BAK = r'D:\G22_PROJECT_MEMORY\_backups\20261129_game_tweaks\bbu'
os.makedirs(BAK, exist_ok=True)

PAT = re.compile(r'gainexp\(\s*(\d+)\s*,\s*(\d+)\s*\)')


def sub_file(path):
    with open(path, 'r', encoding='utf-16') as fp:
        text = fp.read()
    total_before = 0
    total_after = 0
    n = 0

    def repl(m):
        nonlocal total_before, total_after, n
        cnt = int(m.group(1))
        exp = int(m.group(2))
        ne = max(1, round(exp * RATE))
        total_before += cnt * exp
        total_after += cnt * ne
        n += 1
        return f'gainexp({cnt},{ne})'

    new = PAT.sub(repl, text)
    if APPLY and n:
        tag = os.path.basename(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(path))))))
        bakp = os.path.join(BAK, tag + '_' + os.path.basename(path) + '.bak')
        if not os.path.exists(bakp):
            shutil.copy2(path, bakp)
        with open(path, 'w', encoding='utf-16') as fp:
            fp.write(new)
    return n, total_before, total_after


for d in DIRS:
    if not os.path.isdir(d):
        print(f'[跳过] {d}')
        continue
    files = sorted(f for f in os.listdir(d) if f.lower().endswith('.xml'))
    nf = 0
    tb = ta = 0
    for f in files:
        n, b, a = sub_file(os.path.join(d, f))
        if n:
            nf += 1
            tb += b
            ta += a
    print(f'{d}')
    print(f'   任务文件 {len(files)} 个，含 gainexp 的 {nf} 个；经验 {tb} -> {ta} ({ta/tb*100:.2f}%)')
print('[dry-run]' if not APPLY else '[已落盘]')
