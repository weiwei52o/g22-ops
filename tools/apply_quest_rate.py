# -*- coding: utf-8 -*-
"""对指定目录的 GameQuest 任务按倍率压缩 gainexp 经验（只改第二个数字）"""
import re, os, sys, shutil

TARGET = sys.argv[1]
RATE = float(sys.argv[2]) if len(sys.argv) > 2 else 0.1
APPLY = len(sys.argv) > 3 and sys.argv[3].lower() == 'apply'
BAK = r'D:\G22_PROJECT_MEMORY\_backups\20261129_game_tweaks\quest_' + os.path.basename(TARGET)
os.makedirs(BAK, exist_ok=True)
PAT = re.compile(r'gainexp\(\s*(\d+)\s*,\s*(\d+)\s*\)')

tb = ta = 0
nf = 0
for f in sorted(os.listdir(TARGET)):
    if not f.lower().endswith('.xml'):
        continue
    p = os.path.join(TARGET, f)
    with open(p, 'r', encoding='utf-16') as fp:
        text = fp.read()
    b = a = 0

    box = [0, 0]

    def repl(m):
        cnt = int(m.group(1)); exp = int(m.group(2))
        ne = max(1, round(exp * RATE))
        box[0] += cnt * exp
        box[1] += cnt * ne
        return f'gainexp({cnt},{ne})'
    new = PAT.sub(repl, text)
    b, a = box[0], box[1]
    if a:
        nf += 1; tb += b; ta += a
    if APPLY and a:
        bakp = os.path.join(BAK, f + '.bak')
        if not os.path.exists(bakp):
            shutil.copy2(p, bakp)
        with open(p, 'w', encoding='utf-16') as fp:
            fp.write(new)

print(f'{TARGET}: 文件 {nf} 个，经验 {tb} -> {ta} ({ta/tb*100:.2f}%)  {"[已落盘]" if APPLY else "[dry-run]"}')
