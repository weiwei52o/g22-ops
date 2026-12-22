# -*- coding: utf-8 -*-
"""
补丁：处理 apply_skill_rate.py 主正则覆盖不到的「缺逗号」畸形写法
形如 add(0.01, 5000 "对敌人展开攻击")  —— 次数与描述之间没有逗号
仅匹配该形态，已标准化的行不受影响，可安全重复执行。
"""
import re, sys, math, os

RATE = float(sys.argv[1]) if len(sys.argv) > 1 else 0.25
APPLY = len(sys.argv) > 2 and sys.argv[2].lower() == 'apply'

FILES = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt',
    r'D:\g22\_newshop\server\GameServer64_house\data\local\xml\SkillLevelDescription.china.txt',
    r'D:\g22\_newshop\server\NpcClient_ch1\data\local\xml\SkillLevelDescription.china.txt',
    r'D:\g22\_newshop\server\NpcClient_house\data\local\xml\SkillLevelDescription.china.txt',
]

# 第二个数字后面直接跟（可选空白 +）引号，没有逗号
PAT = re.compile(r'add\(\s*([0-9]+(?:\.[0-9]+)?)\s*,\s*([0-9]+)(\s*")')


def fmt(v):
    s = f'{v:.4f}'.rstrip('0').rstrip('.')
    return s if s else '0'


def make_repl(stats):
    def repl(m):
        ov = float(m.group(1)); on = int(m.group(2)); tail = m.group(3)
        total = ov * on
        nv = round(ov * RATE, 4)
        if nv < 0.0001:
            nv = 0.0001
        nn = math.ceil(on / RATE)
        need = math.ceil(total / nv - 1e-9)
        if need > nn:
            nn = need
        if nn > 32767:
            nn = 32767
            nv = math.ceil(total / nn * 10000) / 10000
        stats['n'] += 1
        stats['before'] += total
        stats['after'] += nv * nn
        if nv * nn + 1e-9 < total:
            stats['bad'] += 1
        return f'add({fmt(nv)}, {nn}{tail}'
    return repl


for f in FILES:
    if not os.path.exists(f):
        print(f'[跳过] {f}')
        continue
    text = open(f, 'r', encoding='utf-16').read()
    st = {'n': 0, 'before': 0.0, 'after': 0.0, 'bad': 0}
    new = PAT.sub(make_repl(st), text)
    print(f'{os.path.basename(os.path.dirname(f))}: 处理 {st["n"]} 处, '
          f'总量 {st["before"]:.1f} -> {st["after"]:.1f}, 上限不达标 {st["bad"]}')
    if APPLY and st['n']:
        open(f, 'w', encoding='utf-16').write(new)
        print('  [已落盘]')
